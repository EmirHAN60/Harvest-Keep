import Foundation

/// Everything that survives closing the app: gems, best score and which purchases were already paid out.
/// Stored on the device only. There is no account and no server.
final class PlayerProfile {
    private struct State: Codable {
        var gems = 0
        var best = 0
        var hasWelcomeGift = false
        var isMuted = false
        var knownSkills: Set<SkillKind> = []
        /// Gems granted per App Store transaction, so nothing is ever paid out twice.
        var credited: [String: Int] = [:]
        var refunded: Set<String> = []

        init() {}

        /// Missing keys keep their defaults, so adding a field in an update never wipes saved gems.
        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            gems = try values.decodeIfPresent(Int.self, forKey: .gems) ?? 0
            best = try values.decodeIfPresent(Int.self, forKey: .best) ?? 0
            hasWelcomeGift = try values.decodeIfPresent(Bool.self, forKey: .hasWelcomeGift) ?? false
            isMuted = try values.decodeIfPresent(Bool.self, forKey: .isMuted) ?? false
            knownSkills = try values.decodeIfPresent(Set<SkillKind>.self, forKey: .knownSkills) ?? []
            credited = try values.decodeIfPresent([String: Int].self, forKey: .credited) ?? [:]
            refunded = try values.decodeIfPresent(Set<String>.self, forKey: .refunded) ?? []
        }
    }

    private let defaults: UserDefaults
    private let key = "playerProfile"
    private var state: State

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(State.self, from: $0) }
        state = saved ?? State()
    }

    var gems: Int { state.gems }
    var best: Int { state.best }

    /// Returns true when `score` sets a new best.
    @discardableResult
    func submit(_ score: Int) -> Bool {
        guard score > state.best else { return false }
        state.best = score
        save()
        return true
    }

    var isMuted: Bool {
        get { state.isMuted }
        set {
            state.isMuted = newValue
            save()
        }
    }

    // MARK: Gems

    /// Adds the one-time starting gems. Later calls do nothing.
    func giveWelcomeGift(_ amount: Int) {
        guard !state.hasWelcomeGift else { return }
        state.hasWelcomeGift = true
        state.gems += amount
        save()
    }

    func earn(_ amount: Int) {
        state.gems += amount
        save()
    }

    /// Returns false, and takes nothing, when there aren't enough gems.
    func spend(_ amount: Int) -> Bool {
        guard amount >= 0, state.gems >= amount else { return false }
        state.gems -= amount
        save()
        return true
    }

    /// Pays out a purchase. Returns false when this transaction was already paid out.
    @discardableResult
    func credit(_ amount: Int, transaction: UInt64) -> Bool {
        let id = String(transaction)
        guard state.credited[id] == nil else { return false }
        state.credited[id] = amount
        state.gems += amount
        save()
        return true
    }

    /// Takes back the gems of a refunded purchase, never going below zero.
    func refund(transaction: UInt64) {
        let id = String(transaction)
        guard let amount = state.credited[id], state.refunded.insert(id).inserted else { return }
        state.gems = max(0, state.gems - amount)
        save()
    }

    // MARK: Skills

    /// The first use of each skill shows an explanation before spending gems.
    func knows(_ skill: SkillKind) -> Bool { state.knownSkills.contains(skill) }

    func learn(_ skill: SkillKind) {
        guard state.knownSkills.insert(skill).inserted else { return }
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: key)
    }
}
