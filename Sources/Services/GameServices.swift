import Foundation

/// The long-lived objects behind a play session: saved profile, sound, gem shop and ads.
/// All of them keep working, or step aside quietly, without a connection.
@MainActor
final class GameServices {
    let profile: PlayerProfile
    let store: GemStore
    let sound: SoundPlayer
    let consent = AdConsent()
    let ads: InterstitialAds
    let video: RewardedVideo
    private let hasAds: Bool

    init(monetization: MonetizationConfig = .current) {
        profile = PlayerProfile()
        sound = SoundPlayer(isMuted: profile.isMuted)
        store = GemStore(packs: monetization.gemPacks, profile: profile)
        ads = InterstitialAds(unitID: monetization.interstitialUnitID)
        video = RewardedVideo(unitID: monetization.rewardedUnitID)
        hasAds = !monetization.interstitialUnitID.isEmpty || !monetization.rewardedUnitID.isEmpty
    }

    func start() {
        store.start()
        sound.start()
        guard hasAds else { return }
        consent.start { [ads, video] in
            ads.start()
            video.start()
        }
    }
}
