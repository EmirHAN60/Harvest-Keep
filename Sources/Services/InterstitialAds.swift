import GoogleMobileAds
import OSLog
import UIKit

/// Loads and shows AdMob interstitials. Every failure ends in "no ad", never in a blocked game.
/// When one is allowed is decided by `AdService`.
@MainActor
final class InterstitialAds: NSObject {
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

    var isReady: Bool { slot.ad != nil }

    /// `completion` always runs exactly once.
    func show(from presenter: UIViewController, completion: @escaping () -> Void) {
        guard let ad = slot.ad else { return completion() }
        self.completion = completion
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
