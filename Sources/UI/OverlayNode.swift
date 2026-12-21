import SpriteKit

/// Full-screen card used for both "paused" and "game over". A tap anywhere continues.
@MainActor
final class OverlayNode: SKNode {
    private let card = SKNode()
    private let button = SKNode()
    private var age: CGFloat = 0

    private init(size: CGSize) {
        super.init()
        zPosition = 100
        let dim = SKSpriteNode(color: UIColor(hex: 0x0B1026, alpha: 0.62), size: CGSize(width: size.width * 1.2, height: size.height * 1.2))
        addChild(dim)
        card.zPosition = 1
        addChild(card)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Overlays are created in code")
    }

    static func gameOver(size: CGSize, score: Int, best: Int, isNewBest: Bool, wave: Int) -> OverlayNode {
        let overlay = OverlayNode(size: size)
        overlay.addPanel(height: 330)
        overlay.addLine(L10n.gameOver, size: 30, y: 122)
        overlay.addLine(L10n.wave(wave), size: 15, y: 90, color: Theme.textDim)
        overlay.addLine(L10n.score, size: 14, y: 54, color: Theme.textDim)
        overlay.addLine(score.formatted(), size: 58, y: 14)
        overlay.addLine(isNewBest ? L10n.newBest : L10n.best(best), size: 18, y: -32, color: isNewBest ? Theme.coin : Theme.textDim)
        overlay.addButton(L10n.replay, y: -104, icon: IconFactory.replay())
        return overlay
    }

    static func paused(size: CGSize) -> OverlayNode {
        let overlay = OverlayNode(size: size)
        overlay.addPanel(height: 200)
        overlay.addLine(L10n.paused, size: 30, y: 52)
        overlay.addButton(L10n.resume, y: -34, icon: nil)
        return overlay
    }

    func update(_ dt: CGFloat) {
        age += dt
        let t = min(age / 0.22, 1)
        card.setScale(0.8 + 0.2 * t + sin(t * .pi) * 0.06)
        alpha = t
        button.setScale(1 + sin(age * 5) * 0.03)
    }

    private func addPanel(height: CGFloat) {
        let panel = Shape.roundedRect(CGRect(x: -150, y: -height / 2, width: 300, height: height), radius: 28,
                                      fill: Theme.panel, stroke: Theme.panelLight, lineWidth: 4)
        card.addChild(panel)
    }

    private func addLine(_ text: String, size: CGFloat, y: CGFloat, color: UIColor = Theme.text) {
        let label = Shape.label(text, size: size, color: color)
        label.fit(width: 264)
        label.position = CGPoint(x: 0, y: y)
        label.zPosition = 1
        card.addChild(label)
    }

    private func addButton(_ title: String, y: CGFloat, icon: SKNode?) {
        button.position = CGPoint(x: 0, y: y)
        button.zPosition = 1
        card.addChild(button)
        button.addChild(Shape.roundedRect(CGRect(x: -115, y: -32, width: 230, height: 64), radius: 22, fill: Theme.positive))
        let label = Shape.label(title, size: 25)
        label.fit(width: icon == nil ? 200 : 150)
        label.zPosition = 1
        button.addChild(label)
        if let icon {
            let rowWidth = label.frame.width + 42
            icon.position = CGPoint(x: -rowWidth / 2 + 15, y: 0)
            icon.zPosition = 1
            button.addChild(icon)
            label.position.x = 21
        }
    }
}
