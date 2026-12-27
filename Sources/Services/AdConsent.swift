import GoogleMobileAds
import OSLog
import UIKit
import UserMessagingPlatform

/// Privacy consent for all ads. Starts the ads SDK once consent allows it.
@MainActor
final class AdConsent {
    private var form: ConsentForm?
    private var whenAllowed: (() -> Void)?
    private var isSDKStarted = false
    private let log = Logger(subsystem: "HarvestKeep", category: "ads")

    /// Checks consent and calls `whenAllowed` when ads may load, now or later. It can run more than once.
    /// Never shows anything.
    func start(whenAllowed: @escaping () -> Void) {
        self.whenAllowed = whenAllowed
        ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters()) { [weak self] error in
            let reason = error?.localizedDescription
            Task { @MainActor in await self?.infoArrived(failure: reason) }
        }
        // Consent from an earlier launch is available right away.
        continueIfAllowed()
    }

    /// Asks for consent where the law requires it. Call only while the game is waiting for the player.
    func askIfNeeded(from presenter: UIViewController) {
        guard let form, ConsentInformation.shared.consentStatus == .required else { return }
        self.form = nil
        Task {
            do {
                try await form.present(from: presenter)
            } catch {
                log.error("Consent form failed: \(error.localizedDescription)")
            }
            continueIfAllowed()
        }
    }

    /// True where players must be able to change their privacy choice later.
    var needsPrivacyButton: Bool {
        whenAllowed != nil && ConsentInformation.shared.privacyOptionsRequirementStatus == .required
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

    private func infoArrived(failure: String?) async {
        if let failure { log.error("Consent info didn't load: \(failure)") }
        continueIfAllowed()
        guard ConsentInformation.shared.consentStatus == .required else { return }
        form = try? await ConsentForm.load()
    }

    private func continueIfAllowed() {
        guard ConsentInformation.shared.canRequestAds else { return }
        if !isSDKStarted {
            isSDKStarted = true
            MobileAds.shared.start(completionHandler: nil)
        }
        whenAllowed?()
    }
}
