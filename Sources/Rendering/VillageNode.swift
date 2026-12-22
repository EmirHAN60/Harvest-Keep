import SpriteKit

/// The archer towers and walls that appear as the village grows.
@MainActor
final class VillageNode: SKNode {
    private let config: GameConfig
    private let baker: TextureBaker
    private let walls = SKNode()
    private var towers: [SKSpriteNode] = []
    /// How far each tower still leans back from its last shot, 0...1.
    private var recoil: [CGFloat] = []

    init(config: GameConfig, baker: TextureBaker) {
        self.config = config
        self.baker = baker
        super.init()
        addChild(walls)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("The village is created in code")
    }

    /// Matches the simulation. Returns where new towers were built.
    @discardableResult
    func show(level: Int, towers built: [Tower], skinTier: Int, roads: [Road]) -> [Vec2] {
        walls.removeAllChildren()
        if level > 0 { buildWalls(level: level, roads: roads) }
        let new = built.dropFirst(towers.count).map(\.position)
        for ground in new {
            let sprite = SKSpriteNode()
            place(sprite, at: ground, in: self)
            towers.append(sprite)
            recoil.append(0)
        }
        upgradeTowers(skinTier: skinTier)
        return new
    }

    /// Gives every tower the look of this tier.
    func upgradeTowers(skinTier: Int) {
        let tier = SkinTier(index: skinTier, side: .ally)
        for tower in towers { baker.apply("tower.\(tier.key)", to: tower) { TowerArt.draw(tier: tier) } }
    }

    func showShot(from index: Int) {
        guard recoil.indices.contains(index) else { return }
        recoil[index] = 1
    }

    func update(_ dt: CGFloat) {
        for (index, tower) in towers.enumerated() where recoil[index] > 0 {
            recoil[index] = max(0, recoil[index] - dt * 6)
            tower.yScale = 1 - recoil[index] * 0.03
        }
    }

    /// Walls along the two far sides, so they never cover the village. Roads get a gap.
    private func buildWalls(level: Int, roads: [Road]) {
        let corner = config.walkableMin - Vec2(0.55, 0.55)
        let step = 0.56
        for index in 0..<17 {
            let offset = Double(index) * step
            for ground in [corner + Vec2(offset, 0), corner + Vec2(0, offset)] where index > 0 || ground == corner {
                guard !roads.contains(where: { $0.covers(ground, margin: 0.75) }) else { continue }
                place(baker.sprite("wall.\(level)") { SpriteFactory.wall(level: level) }, at: ground, in: walls)
            }
        }
    }

    private func place(_ sprite: SKSpriteNode, at ground: Vec2, in parent: SKNode) {
        sprite.position = IsoProjection.point(ground)
        sprite.zPosition = IsoProjection.depth(ground)
        parent.addChild(sprite)
    }
}
