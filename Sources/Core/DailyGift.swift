import Foundation

/// Decides when the free daily gems can be collected: once per calendar day on the device's clock.
enum DailyGift {
    /// The local calendar day of a date, as a number that grows by one every day.
    static func day(of date: Date, timeZone: TimeZone = .current) -> Int {
        var local = Calendar(identifier: .gregorian), neutral = local
        local.timeZone = timeZone
        neutral.timeZone = .gmt
        // The same day in a fixed time zone, so summer time never skips or repeats a day number.
        let parts = local.dateComponents([.year, .month, .day], from: date)
        guard let midnight = neutral.date(from: DateComponents(year: parts.year, month: parts.month, day: parts.day)) else { return 0 }
        return Int((midnight.timeIntervalSince1970 / 86_400).rounded())
    }

    /// Turning the clock back by a day doesn't bring a second gift. After a badly wrong clock the gift returns by itself.
    static func isReady(lastDay: Int?, today: Int) -> Bool {
        guard let lastDay else { return true }
        return today > lastDay || lastDay > today + 1
    }
}

/// When the local reminders appear. A few in the first days, then silence until the game is opened again.
enum ReminderPlan {
    enum Kind: Equatable {
        case dailyGift
        /// A line about the farm, without any offer. The number picks the text.
        case recall(Int)
    }

    struct Entry: Equatable {
        let kind: Kind
        let date: Date
    }

    static let hour = 18
    /// Days after today. Gift and recall reminders never share a day.
    private static let giftDays = [1, 2, 3, 7]
    private static let recallDays = [5, 12]

    static func entries(from now: Date, isGiftClaimed: Bool, calendar: Calendar = .current) -> [Entry] {
        func date(in days: Int) -> Date? {
            guard let day = calendar.date(byAdding: .day, value: days, to: now) else { return nil }
            return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)
        }
        var gifts = giftDays
        // Today's gift is still waiting, so remind this evening too.
        if !isGiftClaimed { gifts.insert(0, at: 0) }
        var all: [(kind: Kind, days: Int)] = gifts.map { (.dailyGift, $0) }
        for (number, days) in recallDays.enumerated() { all.append((.recall(number), days)) }
        return all.compactMap { item -> Entry? in
            // Nothing within the next hour: the player has only just been here.
            guard let date = date(in: item.days), date.timeIntervalSince(now) > 3600 else { return nil }
            return Entry(kind: item.kind, date: date)
        }
    }
}
