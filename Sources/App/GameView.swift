import SpriteKit
import SwiftUI

struct GameView: UIViewRepresentable {
    func makeUIView(context: Context) -> GameSKView { GameSKView(frame: .zero) }
    func updateUIView(_ uiView: GameSKView, context: Context) {}
}

/// Hosts the scene and keeps its size and safe area in step with the window.
final class GameSKView: SKView {
    private var gameScene: GameScene?
    private let services = GameServices()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        ignoresSiblingOrder = true
        preferredFramesPerSecond = 60
        services.start()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("The game view is created in code")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        refreshLayout()
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        refreshLayout()
    }

    private func refreshLayout() {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let insets = window?.safeAreaInsets ?? safeAreaInsets
        if let gameScene {
            gameScene.layout(viewSize: bounds.size, viewInsets: insets)
        } else {
            let scene = GameScene(config: .standard, services: services)
            scene.layout(viewSize: bounds.size, viewInsets: insets)
            gameScene = scene
            presentScene(scene)
        }
    }
}
