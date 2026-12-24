import SpriteKit

/// The archer towers and walls that appear as the village grows.
@MainActor
final class VillageNode: SKNode {
    private let config: GameConfig
    private let baker: TextureBaker
    private let walls = SKNode()
    private var towers: [TowerNode] = []
    private(set) var covers: [Cover] = []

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
            // Archers look at the main road until their first shot.
            let isLeftOfRoad = IsoProjection.point(ground).x < IsoProjection.point(config.lane.main.endPoint).x
            let tower = TowerNode(baker: baker, facing: isLeftOfRoad ? 1 : -1)
            place(tower, at: ground, in: self)
            towers.append(tower)
            covers.append(Cover(tower, at: ground, halfWidth: 30))
        }
        upgradeTowers(skinTier: skinTier)
        return new
    }

    /// Gives every tower the look of this tier.
    func upgradeTowers(skinTier: Int) {
        let tier = SkinTier(index: skinTier, side: .ally)
        for tower in towers { tower.show(tier: tier) }
    }

    func showShot(from index: Int, at target: Vec2) {
        guard towers.indices.contains(index) else { return }
        towers[index].shoot(at: target)
    }

    func update(_ dt: CGFloat, isRaging: Bool) {
        for tower in towers { tower.update(dt, isRaging: isRaging) }
    }

    /// Walls along the two far sides, so they never cover the village. Roads get a gap.
    private func buildWalls(level: Int, roads: [Road]) {
        let corner = config.walkableMin - Vec2(0.55, 0.55)
        let step = 0.56
        for index in 0..<17 {
            let offset = Double(index) * step
            for ground in [corner + Vec2(offset, 0), corner + Vec2(0, offset)] where index > 0 || ground == corner {
                guard !roads.contains(where: { $0.covers(ground, margin: 0.75) }) else { continue }
                place(baker.sprite("wall.\(level)", finish: .building) { SpriteFactory.wall(level: level) }, at: ground, in: walls)
            }
        }
    }

    private func place(_ node: SKNode, at ground: Vec2, in parent: SKNode) {
        node.position = IsoProjection.point(ground)
        node.zPosition = IsoProjection.depth(ground)
        parent.addChild(node)
    }
}
