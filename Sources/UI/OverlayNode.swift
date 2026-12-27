import SpriteKit

/// Everything a tap on a card can ask for. `GameScene` carries it out.
enum CardAction: Equatable {
    case resume, replay, openShop, closeShop, privacy, declineLastStand, toggleSound
    case openSettings, closeSettings, toggleReminders, openPrivacyPolicy
    case collectGift, acceptReminders, declineReminders
    case showShelf(ShopShelf), restorePurchases, toggleWearing(Perk)
    case watchVideo(VideoReward)
    case use(SkillKind)
    case boost(LastStandBoost.Kind)
    case buy(productID: String)
}

/// What a player gets for watching a video to the end.
enum VideoReward: Equatable {
    /// Troops and repairs in the last stand.
    case lastStand
    /// Goes on after the castle fell.
    case continueRun
    /// Uses a skill without paying gems.
    case skill(SkillKind)
    /// Collects the daily gems, doubled.
    case dailyGift
}

/// A dimmed screen with a card on top. The cards themselves are built in `OverlayNode+Cards.swift`.
@MainActor
final class OverlayNode: SKNode {
    private struct Target {
        let node: SKNode
        let size: CGSize
        let action: CardAction
    }

    let card = SKNode()
    private let defaultAction: CardAction?
    private var targets: [Target] = []
    private var pulsing: SKNode?
    private var age: CGFloat = 0

    /// `defaultAction` answers taps that miss every button. Cards that spend gems leave it out.
    init(size: CGSize, defaultAction: CardAction?) {
        self.defaultAction = defaultAction
        super.init()
        let dim = SKSpriteNode(color: UIColor(hex: 0x0B1026, alpha: 0.66), size: CGSize(width: size.width * 1.2, height: size.height * 1.2))
        addChild(dim)
        card.zPosition = 1
        addChild(card)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Overlays are created in code")
    }

    /// `point` is in the overlay's own coordinates.
    func action(at point: CGPoint) -> CardAction? {
        let local = CGPoint(x: point.x - card.position.x, y: point.y - card.position.y)
        let hit = targets.last { target in
            abs(local.x - target.node.position.x) <= target.size.width / 2 + 4
                && abs(local.y - target.node.position.y) <= target.size.height / 2 + 4
        }
        return hit?.action ?? defaultAction
    }

    func update(_ dt: CGFloat) {
        age += dt
        let t = min(age / 0.22, 1)
        card.setScale(0.8 + 0.2 * t + sin(t * .pi) * 0.06)
        alpha = t
        pulsing?.setScale(1 + sin(age * 5) * 0.03)
    }

    /// Skips the entrance, for cards that are redrawn with new content.
    func finishEntrance() {
        age = 1
        update(0)
    }

    // MARK: Building blocks

    func add(_ node: SKNode, at point: CGPoint = .zero, depth: CGFloat = 1) {
        node.position = point
        node.zPosition = depth
        card.addChild(node)
    }

    func addPanel(width: CGFloat = 300, height: CGFloat, centerY: CGFloat = 0) {
        let rect = CGRect(x: -width / 2, y: centerY - height / 2, width: width, height: height)
        add(Shape.roundedRect(rect.offsetBy(dx: 0, dy: -7), radius: 28, fill: UIColor(hex: 0x0B1026, alpha: 0.6)), depth: 0)
        add(Shape.roundedRect(rect, radius: 28, fill: Theme.panel, stroke: Theme.panelLight, lineWidth: 4), depth: 0.1)
    }

    func addLine(_ text: String, size: CGFloat, at point: CGPoint, color: UIColor = Theme.text, width: CGFloat = 264,
                 align: SKLabelHorizontalAlignmentMode = .center) {
        let label = Shape.label(text, size: size, color: color, align: align)
        label.fit(width: width)
        add(label, at: point)
    }

    /// Text that wraps onto several lines.
    func addParagraph(_ text: String, size: CGFloat, at point: CGPoint, color: UIColor = Theme.textDim, width: CGFloat) {
        let label = Shape.label(text, size: size, color: color)
        label.numberOfLines = 3
        label.lineBreakMode = .byWordWrapping
        label.preferredMaxLayoutWidth = width
        add(label, at: point)
    }

    /// Makes `node` tappable. Add it with `add` or as part of a button first.
    func addTarget(_ node: SKNode, size: CGSize, action: CardAction) {
        targets.append(Target(node: node, size: size, action: action))
    }

    /// The card's main button: large, green and gently pulsing.
    func addMainButton(_ title: String, at point: CGPoint, icon: SKNode? = nil, width: CGFloat = 230, textSize: CGFloat = 25,
                       color: UIColor = Theme.positive, action: CardAction) {
        let button = SKNode()
        add(button, at: point)
        button.addChild(Shape.roundedRect(CGRect(x: -width / 2, y: -32, width: width, height: 64), radius: 22, fill: color))
        let label = Shape.label(title, size: textSize)
        label.fit(width: width - (icon == nil ? 30 : 74))
        label.zPosition = 1
        button.addChild(label)
        if let icon {
            let rowWidth = label.frame.width + 42
            icon.position = CGPoint(x: -rowWidth / 2 + 15, y: 0)
            icon.zPosition = 1
            button.addChild(icon)
            label.position.x = 21
        }
        pulsing = button
        addTarget(button, size: CGSize(width: width, height: 64), action: action)
    }

    func addSmallButton(_ title: String, at point: CGPoint, width: CGFloat = 180, color: UIColor = Theme.panelLight, action: CardAction) {
        let button = SKNode()
        add(button, at: point)
        button.addChild(Shape.roundedRect(CGRect(x: -width / 2, y: -20, width: width, height: 40), radius: 15, fill: color))
        let label = Shape.label(title, size: 16)
        label.fit(width: width - 20)
        label.zPosition = 1
        button.addChild(label)
        addTarget(button, size: CGSize(width: width, height: 40), action: action)
    }

    /// A gem icon followed by a number, centered on `point`.
    @discardableResult
    func addGemAmount(_ amount: Int, size: CGFloat, at point: CGPoint, color: UIColor = Theme.text, depth: CGFloat = 1) -> SKNode {
        let row = SKNode()
        let gem = SpriteFactory.gem()
        gem.setScale(size / 20)
        let label = Shape.label(amount.formatted(), size: size, color: color, align: .left)
        let gap = size * 0.3
        let total = size + gap + label.frame.width
        gem.position = CGPoint(x: -total / 2 + size / 2, y: 0)
        label.position = CGPoint(x: -total / 2 + size + gap, y: 0)
        row.addChild(gem)
        row.addChild(label)
        add(row, at: point, depth: depth)
        return row
    }
}
