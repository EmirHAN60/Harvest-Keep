import UIKit

/// Where ads come from. Every `completion` runs exactly once, whatever happens.
@MainActor
protocol AdProvider: AnyObject {
    var isInterstitialReady: Bool { get }
    var isVideoReady: Bool { get }
    /// Starts loading. Interstitials are left out for players who removed them.
    func start(withInterstitials: Bool)
    func showInterstitial(from presenter: UIViewController, completion: @escaping () -> Void)
    /// `completion` gets true only when the video was watched long enough.
    func showVideo(from presenter: UIViewController, completion: @escaping (Bool) -> Void)
}

/// Google AdMob. With the IDs in this repository it only ever shows Google's test ads.
@MainActor
final class AdMobProvider: AdProvider {
    private let interstitials: InterstitialAds
    private let videos: RewardedVideo
    private let consent: AdConsent
    private let hasUnits: Bool

    init(monetization: MonetizationConfig, consent: AdConsent) {
        interstitials = InterstitialAds(unitID: monetization.interstitialUnitID)
        videos = RewardedVideo(unitID: monetization.rewardedUnitID)
        hasUnits = !monetization.interstitialUnitID.isEmpty || !monetization.rewardedUnitID.isEmpty
        self.consent = consent
    }

    var isInterstitialReady: Bool { interstitials.isReady }
    var isVideoReady: Bool { videos.isReady }

    func start(withInterstitials: Bool) {
        guard hasUnits else { return }
        consent.start { [interstitials, videos] in
            if withInterstitials { interstitials.start() }
            videos.start()
        }
    }

    func showInterstitial(from presenter: UIViewController, completion: @escaping () -> Void) {
        interstitials.show(from: presenter, completion: completion)
    }

    func showVideo(from presenter: UIViewController, completion: @escaping (Bool) -> Void) {
        videos.show(from: presenter, completion: completion)
    }
}

/// The only place the game asks for ads.
///
/// - Interstitials appear only after a lost run, never during a fight, and never once Remove Ads was bought.
/// - Rewarded videos are always the player's choice and stay available with Remove Ads.
/// - Debug builds fall back to a mock ad when nothing is loaded, for example offline.
@MainActor
final class AdService {
    var pacing = AdPacing()

    private let providers: [AdProvider]
    private let profile: PlayerProfile

    /// Providers are asked in this order.
    init(providers: [AdProvider], profile: PlayerProfile) {
        self.providers = providers
        self.profile = profile
    }

    func start() {
        for provider in providers { provider.start(withInterstitials: !profile.owns(.removeAds)) }
    }

    var isVideoReady: Bool { providers.contains { $0.isVideoReady } }

    /// Shows an interstitial if one is due and ready. `completion` always runs exactly once.
    func showInterstitialIfDue(from presenter: UIViewController?, completion: @escaping () -> Void) {
        let now = Date()
        guard pacing.isAdDue(at: now, hasRemovedAds: profile.owns(.removeAds)), let presenter,
              let provider = providers.first(where: { $0.isInterstitialReady }) else { return completion() }
        pacing.adShown(at: now)
        provider.showInterstitial(from: presenter, completion: completion)
    }

    /// `completion` always runs exactly once, after the video has closed. It gets true only when the reward was earned.
    func showVideo(from presenter: UIViewController?, completion: @escaping (Bool) -> Void) {
        guard let presenter, let provider = providers.first(where: { $0.isVideoReady }) else { return completion(false) }
        provider.showVideo(from: presenter) { [weak self] isEarned in
            if isEarned { self?.pacing.adShown(at: Date()) }
            completion(isEarned)
        }
    }
}
