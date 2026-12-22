import SpriteKit

/// A small animated character: walk cycle, facing, weapon swing, hit flash and health bar.
@MainActor
final class CharacterNode: SKNode {
    private let rig = SKNode()
    private let legs: [SKSpriteNode]
    private let torso: SKSpriteNode
    private let weapon: SKSpriteNode
    private let barBack = SKSpriteNode(color: UIColor(hex: 0x000000, alpha: 0.5), size: CGSize(width: 28, height: 5))
    private let barFill: SKSpriteNode
    private let baseScale: CGFloat
    private var walkPhase: CGFloat = 0
    private var swingRemaining: CGFloat = 0
    private var flashRemaining: CGFloat = 0
    private var popRemaining: CGFloat = 0
    private(set) var facing: CGFloat = 1
    /// Colors the body while a skill affects this character.
    var statusTint: UIColor?

    private static let swingSeconds: CGFloat = 0.2
    private static let popSeconds: CGFloat = 0.25

    init(look: CharacterLook, baker: TextureBaker, barColor: UIColor = Theme.positive) {
        baseScale = look.scale
        legs = [-4, 4].map { (x: CGFloat) in
            let leg = baker.sprite("leg") { look.drawLeg() }
            leg.position = CGPoint(x: x, y: 9)
            return leg
        }
        torso = baker.sprite("torso.\(look.name).\(look.tier.key)") { look.drawTorso() }
        weapon = baker.sprite("weapon.\(look.weapon.rawValue).\(look.tier.key)") { look.drawWeapon() }
        barFill = SKSpriteNode(color: barColor, size: CGSize(width: 26, height: 3))
        super.init()

        let shadow = baker.sprite("shadow") { Shape.group([Shape.soft(width: 38, height: 20, alpha: 0.5)]) }
        shadow.setScale(look.scale)
        shadow.zPosition = -0.3
        addChild(shadow)
        addChild(rig)
        for leg in legs {
            leg.zPosition = 0.02
            rig.addChild(leg)
        }
        torso.zPosition = 0.05
        rig.addChild(torso)
        weapon.position = CGPoint(x: 11, y: 15)
        weapon.zPosition = 0.08
        rig.addChild(weapon)

        barBack.position = CGPoint(x: 0, y: 58 * look.scale)
        barBack.zPosition = 0.2
        barBack.isHidden = true
        barFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        barFill.position = CGPoint(x: -13, y: 0)
        barFill.zPosition = 0.01
        barBack.addChild(barFill)
        addChild(barBack)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Characters are created in code")
    }

    func swing() { swingRemaining = Self.swingSeconds }
    func flash() { flashRemaining = 0.1 }
    func pop() { popRemaining = Self.popSeconds }

    func setHealth(_ fraction: Double) {
        barBack.isHidden = fraction >= 1
        barFill.xScale = CGFloat(fraction.clamped(to: 0...1))
    }

    func animate(_ dt: CGFloat, velocity: Vec2) {
        let screenX = CGFloat(velocity.x - velocity.y)
        if abs(screenX) > 0.15 { facing = screenX > 0 ? 1 : -1 }

        let speed = CGFloat(velocity.length)
        if speed > 0.05 {
            walkPhase += dt * (7 + speed * 2.2)
        } else {
            walkPhase = 0
        }
        let stride = sin(walkPhase)
        legs[0].zRotation = stride * 0.7
        legs[1].zRotation = -stride * 0.7
        torso.position.y = abs(stride) * 2.5
        torso.zRotation = speed > 0.05 ? -0.06 : 0

        swingRemaining = max(0, swingRemaining - dt)
        let swing = swingRemaining / Self.swingSeconds
        weapon.zRotation = -0.35 - sin(swing * .pi) * 1.5

        flashRemaining = max(0, flashRemaining - dt)
        if flashRemaining > 0 {
            torso.color = Theme.danger
            torso.colorBlendFactor = 0.8
        } else {
            torso.color = statusTint ?? .white
            torso.colorBlendFactor = statusTint == nil ? 0 : 0.6
        }

        popRemaining = max(0, popRemaining - dt)
        let pop = 1 + sin(popRemaining / Self.popSeconds * .pi) * 0.25
        rig.xScale = facing * baseScale * (2 - pop)
        rig.yScale = baseScale * pop
    }
}
