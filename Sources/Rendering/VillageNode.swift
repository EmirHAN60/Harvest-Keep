import SpriteKit

/// The houses and walls that appear as the village grows.
@MainActor
final class VillageNode: SKNode {
    private struct Building {
        let ground: Vec2
        let level: Int
        let key: String
        let draw: @MainActor () -> SKNode
    }

    private let config: GameConfig
    private let baker: TextureBaker
    private var shownLevel = 0
    /// Where the latest growth step built something.
    private(set) var newestBuildings: [Vec2] = []

    init(config: GameConfig, baker: TextureBaker) {
        self.config = config
        self.baker = baker
        super.init()
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("The village is created in code")
    }

    private var buildings: [Building] {
        let spots = config.village
        return [
            Building(ground: spots.cottage, level: 1, key: "cottage.0") { SpriteFactory.cottage(0) },
            Building(ground: spots.well, level: 2, key: "well") { SpriteFactory.well() },
            Building(ground: spots.secondCottage, level: 2, key: "cottage.1") { SpriteFactory.cottage(1) },
            Building(ground: spots.watchtower, level: 3, key: "watchtower") { SpriteFactory.watchtower() }
        ]
    }

    func show(level: Int, roads: [Road]) {
        removeAllChildren()
        guard level > 0 else { return }
        newestBuildings = buildings.filter { $0.level > shownLevel && $0.level <= level }.map(\.ground)
        shownLevel = level
        for building in buildings where building.level <= level {
            place(baker.sprite(building.key, draw: building.draw), at: building.ground)
        }
        buildWalls(level: level, roads: roads)
    }

    /// Walls along the two far sides, so they never cover the village. Roads get a gap.
    private func buildWalls(level: Int, roads: [Road]) {
        let corner = config.walkableMin - Vec2(0.55, 0.55)
        let step = 0.56
        for index in 0..<17 {
            let offset = Double(index) * step
            for ground in [corner + Vec2(offset, 0), corner + Vec2(0, offset)] where index > 0 || ground == corner {
                guard !roads.contains(where: { $0.covers(ground, margin: 0.75) }) else { continue }
                place(baker.sprite("wall.\(level)") { SpriteFactory.wall(level: level) }, at: ground)
            }
        }
    }

    private func place(_ sprite: SKSpriteNode, at ground: Vec2) {
        sprite.position = IsoProjection.point(ground)
        sprite.zPosition = IsoProjection.depth(ground)
        addChild(sprite)
    }
}
