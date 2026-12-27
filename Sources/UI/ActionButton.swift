import SpriteKit

/// A purchase button: icon, localized name and live price. Flat sizes put the icon beside the text.
@MainActor
final class ActionButton: SKNode {
    let action: PurchaseAction
    private let size: CGSize
    private let isFlat: Bool
    private let content = SKNode()
    private let glow: SKShapeNode
    private let coin: SKSpriteNode
    private let price = Shape.label("", size: 14)
    private var shown: (cost: Int, state: PurchaseState)?
    private var pressRemaining: CGFloat = 0
    private var shakeRemaining: CGFloat = 0

    init(action: PurchaseAction, size: CGSize, baker: TextureBaker) {
        self.action = action
        self.size = size
        isFlat = size.height < 60
        let rect = CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)
        glow = Shape.roundedRect(rect, radius: 15, fill: Theme.panel, stroke: Theme.coin, lineWidth: 2.5)
        coin = baker.sprite("coin", finish: .figure, draw: SpriteFactory.coin)
        super.init()
        addChild(content)
        content.addChild(glow)

        let plate = Shape.roundedRect(CGRect(x: rect.minX + 5, y: rect.midY - 10, width: rect.width - 10, height: rect.height / 2 + 5),
                                      radius: 11, fill: Theme.panelLight)
        plate.zPosition = 0.1
        content.addChild(plate)

        plate.isHidden = isFlat
        let icon = IconFactory.icon(for: action)
        icon.position = isFlat ? CGPoint(x: rect.minX + 18, y: 0) : CGPoint(x: 0, y: 14)
        if isFlat { icon.setScale(0.85) }
        icon.zPosition = 0.2
        content.addChild(icon)

        let name = Shape.label(L10n.name(of: action), size: 11, color: Theme.textDim)
        name.fit(width: size.width - (isFlat ? 40 : 8))
        name.position = isFlat ? CGPoint(x: Self.flatCenter, y: 9) : CGPoint(x: 0, y: -18)
        name.zPosition = 1
        content.addChild(name)

        coin.setScale(0.72)
        coin.zPosition = 1
        content.addChild(coin)
        price.zPosition = 1
        content.addChild(price)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Buttons are created in code")
    }

    /// Center of the text beside the icon.
    private static let flatCenter: CGFloat = 14

    func contains(hudPoint point: CGPoint) -> Bool {
        abs(point.x - position.x) <= size.width / 2 + 3 && abs(point.y - position.y) <= size.height / 2 + 3
    }

    func press(accepted: Bool) {
        if accepted { pressRemaining = 0.16 } else { shakeRemaining = 0.25 }
    }

    func update(_ dt: CGFloat, cost: Int, state: PurchaseState) {
        pressRemaining = max(0, pressRemaining - dt)
        shakeRemaining = max(0, shakeRemaining - dt)
        content.setScale(1 - sin(pressRemaining / 0.16 * .pi) * 0.12)
        content.position.x = sin(shakeRemaining * 55) * 4 * (shakeRemaining / 0.25)

        if let shown, shown.cost == cost, shown.state == state { return }
        shown = (cost, state)
        let isMaxed = state == .maxedOut
        price.text = isMaxed ? L10n.full : cost.formatted()
        price.fit(width: size.width - (isFlat ? 32 : 0) - (isMaxed ? 10 : 26))
        price.fontColor = state == .tooExpensive ? Theme.danger : Theme.text
        coin.isHidden = isMaxed
        let rowWidth = price.frame.width + (isMaxed ? 0 : 17)
        let row = isFlat ? CGPoint(x: Self.flatCenter, y: -8) : CGPoint(x: 0, y: -33)
        coin.position = CGPoint(x: row.x - rowWidth / 2 + 6.5, y: row.y)
        price.position = CGPoint(x: row.x + (isMaxed ? 0 : 8.5), y: row.y)
        glow.strokeColor = state == .available ? Theme.coin : Theme.panelLight
        content.alpha = state == .available ? 1 : 0.72
    }
}
