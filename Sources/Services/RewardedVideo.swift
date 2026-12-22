import GoogleMobileAds
import OSLog
import UIKit

/// The video a player can choose to watch in return for help. Without a connection it is never ready,
/// and the game leaves the offer out.
@MainActor
final class RewardedVideo: NSObject {
    private let unitID: String
    private let slot: AdSlot<RewardedAd>
    private var completion: ((Bool) -> Void)?
    private var isRewardEarned = false
    private let log = Logger(subsystem: "HarvestKeep", category: "ads")

    init(unitID: String) {
        self.unitID = unitID
        slot = AdSlot(name: "Rewarded video") { try await RewardedAd.load(with: unitID, request: Request()) }
    }

    func start() {
        if !unitID.isEmpty { slot.start() }
    }

    var isReady: Bool { slot.ad != nil }

    /// `completion` always runs exactly once, after the video has closed. It gets true only when the
    /// player watched long enough to earn the reward.
    func show(from presenter: UIViewController?, completion: @escaping (Bool) -> Void) {
        guard let presenter, let ad = slot.ad else { return completion(false) }
        self.completion = completion
        isRewardEarned = false
        ad.fullScreenContentDelegate = self
        ad.present(from: presenter) { [weak self] in self?.isRewardEarned = true }
    }

    private func finishPresentation() {
        slot.reload()
        let finished = completion
        completion = nil
        finished?(isRewardEarned)
    }
}

extension RewardedVideo: FullScreenContentDelegate {
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        finishPresentation()
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        log.error("Rewarded video didn't show: \(error.localizedDescription)")
        finishPresentation()
    }
}
