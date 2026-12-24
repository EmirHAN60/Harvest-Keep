import GoogleMobileAds
import OSLog
import UIKit

/// Shows AdMob interstitials between runs. Every failure ends in "no ad", never in a blocked game.
@MainActor
final class InterstitialAds: NSObject {
    var pacing = AdPacing()

    private let unitID: String
    private let slot: AdSlot<InterstitialAd>
    private var completion: (() -> Void)?
    private let log = Logger(subsystem: "HarvestKeep", category: "ads")

    init(unitID: String) {
        self.unitID = unitID
        slot = AdSlot(name: "Interstitial") { try await InterstitialAd.load(with: unitID, request: Request()) }
    }

    func start() {
        if !unitID.isEmpty { slot.start() }
    }

    /// Shows an ad if one is due and ready. `completion` always runs exactly once.
    func showIfDue(from presenter: UIViewController?, completion: @escaping () -> Void) {
        let now = Date()
        guard pacing.isAdDue(at: now), let presenter, let ad = slot.ad else { return completion() }
        self.completion = completion
        pacing.adShown(at: now)
        ad.fullScreenContentDelegate = self
        ad.present(from: presenter)
    }

    private func finishPresentation() {
        slot.reload()
        let finished = completion
        completion = nil
        finished?()
    }
}

extension InterstitialAds: FullScreenContentDelegate {
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        finishPresentation()
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        log.error("Interstitial didn't show: \(error.localizedDescription)")
        finishPresentation()
    }
}
