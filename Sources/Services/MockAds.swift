#if DEBUG
import UIKit

/// Stands in for ads while testing without a connection or without ad IDs. Never part of a Release build.
@MainActor
final class MockAds: AdProvider {
    let isInterstitialReady = true
    let isVideoReady = true

    func start(withInterstitials: Bool) {}

    func showInterstitial(from presenter: UIViewController, completion: @escaping () -> Void) {
        presenter.present(MockAdScreen(title: "Mock ad", seconds: 1) { _ in completion() }, animated: true)
    }

    func showVideo(from presenter: UIViewController, completion: @escaping (Bool) -> Void) {
        presenter.present(MockAdScreen(title: "Mock rewarded video", seconds: 3, onClose: completion), animated: true)
    }
}

/// A plain page with a close button. Closing it before the countdown ends earns no reward.
private final class MockAdScreen: UIViewController {
    private let onClose: (Bool) -> Void
    private var secondsLeft: Int
    private let countdown = UILabel()

    init(title: String, seconds: Int, onClose: @escaping (Bool) -> Void) {
        self.onClose = onClose
        secondsLeft = seconds
        super.init(nibName: nil, bundle: nil)
        self.title = title
        modalPresentationStyle = .fullScreen
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Mock ads are created in code")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .darkGray
        let heading = UILabel()
        heading.text = title
        heading.font = .preferredFont(forTextStyle: .title1)
        for label in [heading, countdown] { label.textColor = .white }
        var style = UIButton.Configuration.filled()
        style.title = "Close"
        let close = UIButton(configuration: style, primaryAction: UIAction { [weak self] _ in self?.close() })
        let column = UIStackView(arrangedSubviews: [heading, countdown, close])
        column.axis = .vertical
        column.alignment = .center
        column.spacing = 24
        column.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(column)
        NSLayoutConstraint.activate([
            column.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            column.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
        showCountdown()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Task { [weak self] in
            while let self, self.secondsLeft > 0 {
                try? await Task.sleep(for: .seconds(1))
                self.secondsLeft -= 1
                self.showCountdown()
            }
        }
    }

    private func showCountdown() {
        countdown.text = secondsLeft > 0 ? "\(secondsLeft)" : "Finished"
    }

    private func close() {
        let isFinished = secondsLeft <= 0
        dismiss(animated: true) { [onClose] in onClose(isFinished) }
    }
}
#endif
