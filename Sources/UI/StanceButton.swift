import SpriteKit

/// Switches the army between holding the castle and moving up the roads.
@MainActor
final class StanceButton: SKNode {
    private let size: CGSize
    private let back: SKShapeNode
    private let icons: [Stance: SKNode]
    private let label = Shape.label("", size: 12)
    private var shown: Stance?

    init(size: CGSize) {
        self.size = size
        back = Shape.roundedRect(CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height),
                                 radius: 14, fill: Theme.panel, stroke: Theme.guide, lineWidth: 2.5)
        icons = [.hold: IconFactory.icon(for: .shield), .attack: IconFactory.icon(for: .rage)]
        super.init()
        addChild(back)
        for icon in icons.values {
            icon.setScale(0.68)
            icon.position = CGPoint(x: -size.width / 2 + 18, y: 0)
            icon.zPosition = 1
            addChild(icon)
        }
        label.position = CGPoint(x: 14, y: 0)
        label.zPosition = 1
        addChild(label)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Buttons are created in code")
    }

    func contains(hudPoint point: CGPoint) -> Bool {
        abs(point.x - position.x) <= size.width / 2 + 3 && abs(point.y - position.y) <= size.height / 2 + 3
    }

    func show(_ stance: Stance) {
        guard stance != shown else { return }
        shown = stance
        for (kind, icon) in icons { icon.isHidden = kind != stance }
        label.text = L10n.name(of: stance)
        label.fit(width: size.width - 40)
        back.strokeColor = stance == .attack ? Theme.danger : Theme.guide
    }
}
