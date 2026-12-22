import Foundation

/// The long-lived objects behind a play session: saved profile, gem shop and ads.
/// All three keep working, or step aside quietly, without a connection.
@MainActor
final class GameServices {
    let profile: PlayerProfile
    let store: GemStore
    let ads: InterstitialAds

    init(monetization: MonetizationConfig = .current) {
        profile = PlayerProfile()
        store = GemStore(packs: monetization.gemPacks, profile: profile)
        ads = InterstitialAds(unitID: monetization.interstitialUnitID)
    }

    func start() {
        store.start()
        ads.start()
    }
}
