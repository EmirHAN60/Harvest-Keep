import UIKit
import WebKit

/// Shows the privacy policy. With an address in `Info.plist` it opens that page, otherwise the copy inside the app.
@MainActor
enum PrivacyPolicy {
    static func open(_ address: URL?, from presenter: UIViewController) {
        if let address {
            UIApplication.shared.open(address)
        } else if let page = Bundle.main.url(forResource: "PrivacyPolicy", withExtension: "html") {
            presenter.present(UINavigationController(rootViewController: PrivacyPolicyScreen(page: page)), animated: true)
        }
    }
}

private final class PrivacyPolicyScreen: UIViewController {
    private let page: URL

    init(page: URL) {
        self.page = page
        super.init(nibName: nil, bundle: nil)
        title = L10n.privacyPolicy
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The privacy policy is created in code")
    }

    override func loadView() {
        let web = WKWebView()
        web.loadFileURL(page, allowingReadAccessTo: page)
        view = web
    }
}
