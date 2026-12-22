import GoogleMobileAds
import OSLog
import UIKit
import UserMessagingPlatform

/// Loads and shows AdMob interstitials. Every failure ends in "no ad", never in a blocked game.
@MainActor
final class InterstitialAds: NSObject {
    var pacing = AdPacing()

    private let unitID: String
    private var ad: InterstitialAd?
    private var loadedAt = Date.distantPast
    private var consentForm: ConsentForm?
    private var isStarted = false
    private var isLoading = false
    private var failures = 0
    private var completion: (() -> Void)?
    private let log = Logger(subsystem: "HarvestKeep", category: "ads")
    /// Google discards ads that waited longer than an hour.
    private static let shelfLife: TimeInterval = 55 * 60

    init(unitID: String) {
        self.unitID = unitID
    }

    /// Checks privacy consent and starts loading if it allows ads. Never shows anything.
    func start() {
        guard !unitID.isEmpty else { return }
        ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters()) { [weak self] error in
            let reason = error?.localizedDescription
            Task { @MainActor in await self?.consentInfoArrived(failure: reason) }
        }
        // Consent from an earlier launch is available right away.
        startLoadingIfAllowed()
    }

    /// Asks for consent where the law requires it. Call only while the game is waiting for the player.
    func askForConsentIfNeeded(from presenter: UIViewController) {
        guard let form = consentForm, ConsentInformation.shared.consentStatus == .required else { return }
        consentForm = nil
        Task {
            do {
                try await form.present(from: presenter)
            } catch {
                log.error("Consent form failed: \(error.localizedDescription)")
            }
            startLoadingIfAllowed()
        }
    }

    /// True where players must be able to change their privacy choice later.
    var needsPrivacyButton: Bool {
        !unitID.isEmpty && ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    func showPrivacyOptions(from presenter: UIViewController) {
        Task {
            do {
                try await ConsentForm.presentPrivacyOptionsForm(from: presenter)
            } catch {
                log.error("Privacy options failed: \(error.localizedDescription)")
            }
        }
    }

    /// Shows an ad if one is due and ready. `completion` always runs exactly once.
    func showIfDue(from presenter: UIViewController?, completion: @escaping () -> Void) {
        let now = Date()
        guard pacing.isAdDue(at: now), let presenter else { return completion() }
        guard let ad, now.timeIntervalSince(loadedAt) < Self.shelfLife else {
            self.ad = nil
            startLoadingIfAllowed()
            return completion()
        }
        self.completion = completion
        pacing.adShown(at: now)
        ad.present(from: presenter)
    }

    private func consentInfoArrived(failure: String?) async {
        if let failure { log.error("Consent info didn't load: \(failure)") }
        startLoadingIfAllowed()
        guard ConsentInformation.shared.consentStatus == .required else { return }
        consentForm = try? await ConsentForm.load()
    }

    private func startLoadingIfAllowed() {
        guard !unitID.isEmpty, ConsentInformation.shared.canRequestAds else { return }
        if !isStarted {
            isStarted = true
            MobileAds.shared.start(completionHandler: nil)
        }
        load()
    }

    private func load() {
        guard ad == nil, !isLoading else { return }
        isLoading = true
        Task {
            do {
                let loaded = try await InterstitialAd.load(with: unitID, request: Request())
                loaded.fullScreenContentDelegate = self
                ad = loaded
                loadedAt = Date()
                failures = 0
                log.info("Interstitial ready")
            } catch {
                failures += 1
                log.error("Interstitial didn't load: \(error.localizedDescription)")
            }
            isLoading = false
            if ad == nil { retryLater() }
        }
    }

    /// Waits 30 s, then 60 s, and so on up to about 8 minutes, so an offline phone isn't kept busy.
    private func retryLater() {
        let delay = 30 * pow(2, Double(min(failures - 1, 4)))
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            self?.load()
        }
    }

    private func finishPresentation() {
        ad = nil
        load()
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
