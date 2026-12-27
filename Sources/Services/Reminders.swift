import OSLog
import UserNotifications

/// Local reminders: today's free gems, and now and then a line about the farm. Nothing is sent from a server.
@MainActor
final class Reminders {
    private let profile: PlayerProfile
    private let giftGems: Int
    private let center = UNUserNotificationCenter.current()
    private let log = Logger(subsystem: "HarvestKeep", category: "reminders")

    init(profile: PlayerProfile, giftGems: Int) {
        self.profile = profile
        self.giftGems = giftGems
    }

    /// Clears everything that is planned or already shown, then plans again from now.
    /// Runs whenever the game opens, after the daily gift, and when the switch changes.
    func refresh() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        guard profile.wantsReminders else { return }
        Task {
            let status = await center.notificationSettings().authorizationStatus
            // The switch may have changed while iOS answered.
            guard status == .authorized || status == .provisional, profile.wantsReminders else { return }
            plan()
        }
    }

    /// Turns reminders on. iOS asks the player the first time. Returns false when iOS doesn't allow them.
    func turnOn() async -> Bool {
        var isAllowed = false
        do {
            isAllowed = try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            log.error("Reminders weren't allowed: \(error.localizedDescription)")
        }
        profile.wantsReminders = isAllowed
        refresh()
        return isAllowed
    }

    func turnOff() {
        profile.wantsReminders = false
        refresh()
    }

    private func plan() {
        let entries = ReminderPlan.entries(from: Date(), isGiftClaimed: !profile.isGiftReady())
        for (index, entry) in entries.enumerated() {
            let content = UNMutableNotificationContent()
            switch entry.kind {
            case .dailyGift:
                content.title = L10n.giftReminderTitle
                content.body = L10n.giftReminder(gems: giftGems)
            case .recall(let number):
                content.title = number == 0 ? L10n.harvestReminderTitle : L10n.castleReminderTitle
                content.body = number == 0 ? L10n.harvestReminder : L10n.castleReminder
            }
            content.sound = .default
            let time = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: entry.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: false)
            center.add(UNNotificationRequest(identifier: "reminder.\(index)", content: content, trigger: trigger), withCompletionHandler: nil)
        }
        log.info("Planned \(entries.count) reminders")
    }
}
