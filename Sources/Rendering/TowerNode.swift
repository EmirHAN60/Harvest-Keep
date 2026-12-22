import SpriteKit

/// One archer tower with the archer on top.
@MainActor
final class TowerNode: SKNode {
    private let baker: TextureBaker
    private let rig = SKNode()
    private let base = SKSpriteNode()
    private let front = SKSpriteNode()
    private let archer = SKNode()
    private let torso = SKSpriteNode()
    private let weapon = SKSpriteNode()
    private var facing: CGFloat
    private var shotRemaining: CGFloat = 0
    private var popRemaining: CGFloat = 0

    /// Height of the whole tower, for see-through checks.
    static let height: CGFloat = 125
    private static let size: CGFloat = 0.85
    private static let shotSeconds: CGFloat = 0.22
    private static let popSeconds: CGFloat = 0.35

    init(baker: TextureBaker, facing: CGFloat) {
        self.baker = baker
        self.facing = facing
        super.init()
        weapon.position = CGPoint(x: 12, y: 22)
        for (depth, part) in [torso, weapon].enumerated() {
            part.zPosition = CGFloat(depth) * 0.02
            archer.addChild(part)
        }
        for (depth, part) in [base, archer, front].enumerated() {
            part.zPosition = CGFloat(depth) * 0.1
            rig.addChild(part)
        }
        addChild(rig)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Towers are created in code")
    }

    /// Changes the tower and its archer to the look of this tier.
    func show(tier: SkinTier) {
        let look = CharacterLook.unit(.archer, tier: tier.index)
        baker.apply("tower.base.\(tier.key)", to: base, finish: .building) { TowerArt.base(tier: tier) }
        baker.apply("tower.front.\(tier.key)", to: front, finish: .building) { TowerArt.front(tier: tier) }
        baker.apply("torso.\(look.name).\(tier.key)", to: torso, finish: .figure) { look.drawTorso() }
        baker.apply("weapon.\(look.weapon.rawValue).\(tier.key)", to: weapon, finish: .figure) { look.drawWeapon() }
        archer.position.y = TowerArt.platformHeight(tier: tier) + 1
        popRemaining = Self.popSeconds
        pose()
    }

    func shoot(at target: Vec2) {
        shotRemaining = Self.shotSeconds
        facing = IsoProjection.point(target).x >= position.x ? 1 : -1
    }

    func update(_ dt: CGFloat, isRaging: Bool) {
        torso.color = Theme.color(of: .rage).shaded(1.3)
        torso.colorBlendFactor = isRaging ? 0.6 : 0
        guard shotRemaining > 0 || popRemaining > 0 else { return }
        shotRemaining = max(0, shotRemaining - dt)
        popRemaining = max(0, popRemaining - dt)
        pose()
    }

    private func pose() {
        // The archer leans back after every shot. The whole tower jumps when it is new or changes its look.
        let pull = sin(shotRemaining / Self.shotSeconds * .pi), pop = sin(popRemaining / Self.popSeconds * .pi) * 0.1
        archer.position.x = -facing * pull * 2
        archer.xScale = facing * 0.86
        archer.yScale = 0.86
        rig.xScale = Self.size * (1 - pop)
        rig.yScale = Self.size * (1 + pop)
    }
}
