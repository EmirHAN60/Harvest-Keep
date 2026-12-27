import SpriteKit

/// The swaying pile of bundles on the hero's back, with the MAX cue on top.
/// Big loads split into several columns, so the pile never leaves the screen.
@MainActor
final class StackNode: SKNode {
    private let baker: TextureBaker
    private let maxLabel = Shape.label(L10n.max, size: 17, color: Theme.danger)
    private var bundles: [SKSpriteNode] = []
    private var lean: CGFloat = 0
    private var leanSpeed: CGFloat = 0
    private var time: CGFloat = 0
    private static let bundleHeight: CGFloat = 6.4
    private static let columnHeight = 17
    private static let columnSpacing: CGFloat = 15

    init(baker: TextureBaker) {
        self.baker = baker
        super.init()
        let badge = Shape.roundedRect(CGRect(x: -27, y: -12, width: 54, height: 24), radius: 12, fill: .white)
        badge.zPosition = -0.01
        maxLabel.fit(width: 46)
        let content = SKNode()
        content.addChild(maxLabel)
        content.addChild(badge)
        content.name = "badge"
        content.zPosition = 0.3
        content.isHidden = true
        addChild(content)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Stacks are created in code")
    }

    func update(_ dt: CGFloat, count: Int, isFull: Bool, velocity: Vec2, facing: CGFloat) {
        time += dt
        while bundles.count < count {
            let bundle = baker.sprite("bundle", finish: .figure, draw: SpriteFactory.bundle)
            // Columns further from the hero draw first.
            let column = bundles.count / Self.columnHeight, level = bundles.count % Self.columnHeight
            bundle.zPosition = CGFloat(level) * 0.004 - CGFloat(column) * 0.07
            bundle.setScale(1.45)
            addChild(bundle)
            bundles.append(bundle)
        }
        while bundles.count > count { bundles.removeLast().removeFromParent() }

        // A damped spring makes the pile trail behind the hero's movement.
        let target = -CGFloat(velocity.x - velocity.y) * 0.9
        leanSpeed += ((target - lean) * 90 - leanSpeed * 9) * dt
        lean += leanSpeed * dt
        for (index, bundle) in bundles.enumerated() {
            let column = CGFloat(index / Self.columnHeight), level = CGFloat(index % Self.columnHeight)
            bundle.position = CGPoint(x: lean * level * level * 0.012 - facing * column * Self.columnSpacing,
                                      y: level * Self.bundleHeight + column * 2)
            let settle = (1.45 - bundle.xScale) * min(1, dt * 14)
            bundle.setScale(bundle.xScale + settle)
        }

        guard let badge = childNode(withName: "badge") else { return }
        badge.isHidden = !isFull
        let top = bundles.prefix(Self.columnHeight).last?.position ?? .zero
        badge.position = CGPoint(x: top.x, y: top.y + 28 + sin(time * 7) * 3)
        badge.setScale(1 + sin(time * 9) * 0.06)
    }

    /// Squashes the newest bundle so each pickup is felt.
    func bump() {
        bundles.last?.setScale(2)
    }
}
