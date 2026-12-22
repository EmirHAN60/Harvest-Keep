import SpriteKit

/// A round button for one gem skill: icon, gem price, cooldown and time left while active.
@MainActor
final class SkillButton: SKNode {
    let skill: SkillKind
    static let radius: CGFloat = 23
    private let content = SKNode()
    private let ring: SKShapeNode
    private let cooldownShade: SKShapeNode
    private let status = Shape.label("", size: 15)
    private let price = Shape.label("", size: 11)
    private var pressRemaining: CGFloat = 0
    private var shakeRemaining: CGFloat = 0
    private var time: CGFloat = 0
    private var shownSeconds = -1
    private var shownAffordable: Bool?

    init(skill: SkillKind, cost: Int, baker: TextureBaker) {
        self.skill = skill
        let diameter = Self.radius * 2
        ring = Shape.ellipse(width: diameter, height: diameter, fill: Theme.color(of: skill).shaded(0.85))
        ring.strokeColor = .white
        ring.lineWidth = 2.5
        cooldownShade = Shape.ellipse(width: diameter, height: diameter, fill: UIColor(hex: 0x0B1026, alpha: 0.66))
        super.init()
        addChild(content)
        content.addChild(ring)

        let icon = IconFactory.icon(for: skill)
        icon.setScale(0.85)
        icon.position = CGPoint(x: 0, y: 3)
        icon.zPosition = 0.2
        content.addChild(icon)
        cooldownShade.zPosition = 1
        content.addChild(cooldownShade)
        status.zPosition = 1.2
        status.position = CGPoint(x: 0, y: 3)
        content.addChild(status)

        let tag = Shape.roundedRect(CGRect(x: -20, y: -28, width: 40, height: 15), radius: 7.5, fill: Theme.panel)
        tag.zPosition = 2
        content.addChild(tag)
        let gem = baker.sprite("gem", draw: SpriteFactory.gem)
        gem.setScale(0.52)
        gem.position = CGPoint(x: -11, y: -20.5)
        gem.zPosition = 2.1
        content.addChild(gem)
        price.text = cost.formatted()
        price.position = CGPoint(x: 5, y: -20.5)
        price.zPosition = 2.1
        content.addChild(price)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Buttons are created in code")
    }

    func contains(hudPoint point: CGPoint) -> Bool {
        abs(point.x - position.x) <= Self.radius + 4 && abs(point.y - position.y + 2) <= Self.radius + 5
    }

    func press(accepted: Bool) {
        if accepted { pressRemaining = 0.2 } else { shakeRemaining = 0.25 }
    }

    func update(_ dt: CGFloat, active: Double, cooldown: Double, isAffordable: Bool) {
        time += dt
        pressRemaining = max(0, pressRemaining - dt)
        shakeRemaining = max(0, shakeRemaining - dt)
        let pulse = active > 0 ? sin(time * 8) * 0.05 + 0.05 : 0
        content.setScale(1 + pulse - sin(pressRemaining / 0.2 * .pi) * 0.15)
        content.position.x = sin(shakeRemaining * 55) * 4 * (shakeRemaining / 0.25)

        // While active the button counts down the effect, afterwards the wait.
        let seconds = Int((active > 0 ? active : cooldown).rounded(.up))
        if seconds != shownSeconds {
            shownSeconds = seconds
            status.text = seconds > 0 ? seconds.formatted() : ""
        }
        cooldownShade.isHidden = active > 0 || cooldown == 0
        status.fontColor = active > 0 ? Theme.coin : Theme.text
        if isAffordable != shownAffordable {
            shownAffordable = isAffordable
            price.fontColor = isAffordable ? Theme.text : Theme.danger
        }
    }
}
