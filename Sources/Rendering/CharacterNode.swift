import SpriteKit

/// A small animated character: walk cycle, facing, weapon swing, hit flash and health bar.
@MainActor
final class CharacterNode: SKNode {
    /// Colors the health bar and the ring on the ground, so both sides stay easy to tell apart in a crowd.
    enum Team: String {
        case ally, enemy

        @MainActor var color: UIColor { self == .ally ? Theme.positive : Theme.danger }
    }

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
    private let glow: SKSpriteNode
    private(set) var facing: CGFloat = 1
    /// Colors the body while a skill affects this character.
    var statusTint: UIColor?

    private static let glowStrength: CGFloat = 0.09
    private static let swingSeconds: CGFloat = 0.2
    private static let popSeconds: CGFloat = 0.25

    /// The hero has no team, and so no ring.
    init(look: CharacterLook, baker: TextureBaker, team: Team? = nil) {
        baseScale = look.scale
        legs = [-4, 4].map { (x: CGFloat) in
            let leg = baker.sprite("leg", finish: .figure) { look.drawLeg() }
            leg.position = CGPoint(x: x, y: 12)
            return leg
        }
        torso = baker.sprite(look.torsoPicture)
        weapon = baker.sprite(look.weaponPicture)
        let isGlowingSkin = look.tier.art >= 1
        glow = Shape.soft(width: 74 * look.scale, height: 84 * look.scale, color: isGlowingSkin ? look.tier.trim : (team?.color ?? Theme.coin),
                          at: CGPoint(x: 0, y: 26 * look.scale))
        barFill = SKSpriteNode(color: team?.color ?? Theme.positive, size: CGSize(width: 26, height: 3))
        super.init()

        let shadow = baker.sprite("shadow") { Shape.group([Shape.soft(width: 38, height: 20, alpha: 0.5)]) }
        shadow.setScale(look.scale)
        shadow.zPosition = -0.3
        addChild(shadow)
        if let team {
            let ring = baker.sprite("ring.\(team.rawValue)") {
                let ellipse = Shape.ellipse(width: 40, height: 20, fill: team.color.withAlphaComponent(0.28))
                ellipse.strokeColor = team.color
                ellipse.lineWidth = 2
                return Shape.group([ellipse])
            }
            ring.setScale(look.scale)
            ring.zPosition = -0.25
            addChild(ring)
        }
        addChild(rig)
        for leg in legs {
            leg.zPosition = 0.02
            rig.addChild(leg)
        }
        torso.zPosition = 0.05
        rig.addChild(torso)
        weapon.position = CGPoint(x: 11, y: 18)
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
        glow.blendMode = .add
        glow.isHidden = true
        addChild(glow)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Characters are created in code")
    }

    /// Makes a used body as good as new, so somebody else with the same look can have it.
    func reset() {
        alpha = 1
        setScale(1)
        walkPhase = 0
        swingRemaining = 0
        flashRemaining = 0
        popRemaining = 0
        facing = 1
        statusTint = nil
        setHealth(1)
    }

    func swing() { swingRemaining = Self.swingSeconds }
    func flash() { flashRemaining = 0.1 }
    func pop() { popRemaining = Self.popSeconds }

    /// Lights the character up on dark evenings. The glow lies above the darkness, right under the HUD.
    func setGlow(_ night: Double) {
        glow.isHidden = night <= 0
        glow.alpha = CGFloat(night) * Self.glowStrength
        glow.zPosition = 995 - zPosition
    }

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
            torso.xScale = 1.14
            torso.yScale = 0.9
        } else {
            torso.setScale(1)
            torso.color = statusTint ?? .white
            torso.colorBlendFactor = statusTint == nil ? 0 : 0.6
        }

        popRemaining = max(0, popRemaining - dt)
        let pop = 1 + sin(popRemaining / Self.popSeconds * .pi) * 0.25
        rig.xScale = facing * baseScale * (2 - pop)
        rig.yScale = baseScale * pop
    }
}
