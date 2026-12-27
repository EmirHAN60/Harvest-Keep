import Foundation

/// The long-lived objects behind a play session: saved profile, sound, shop, ads and reminders.
/// All of them keep working, or step aside quietly, without a connection.
@MainActor
final class GameServices {
    let profile: PlayerProfile
    let store: GemStore
    let sound: SoundPlayer
    let consent = AdConsent()
    let ads: AdService
    let reminders: Reminders
    let privacyPolicyURL: URL?

    init(monetization: MonetizationConfig = .current, gems: GemConfig = GameConfig.standard.gems) {
        profile = PlayerProfile()
        sound = SoundPlayer(isMuted: profile.isMuted)
        store = GemStore(packs: monetization.gemPacks, unlocks: monetization.unlocks, profile: profile)
        var providers: [AdProvider] = [AdMobProvider(monetization: monetization, consent: consent)]
        #if DEBUG
        providers.append(MockAds())
        #endif
        ads = AdService(providers: providers, profile: profile)
        reminders = Reminders(profile: profile, giftGems: gems.dailyGift)
        privacyPolicyURL = monetization.privacyPolicyURL
    }

    func start() {
        store.start()
        sound.start()
        ads.start()
    }
}
