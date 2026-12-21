import SpriteKit

/// The static map: grass, enemy lane, yard, soil and scenery.
@MainActor
final class GroundNode: SKNode {
    init(config: GameConfig, baker: TextureBaker) {
        super.init()
        drawGround(config)
        placeScenery(config, baker)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("The ground is created in code")
    }

    private func drawGround(_ config: GameConfig) {
        var layers: [SKNode] = []
        for patch in [Vec2(3, 10), Vec2(11, 2), Vec2(2, 16), Vec2(17, 5), Vec2(22, 12), Vec2(10, 23), Vec2(23, 20)] {
            layers.append(Shape.ellipse(width: 190, height: 84, fill: Theme.grassPatch, at: IsoProjection.point(patch)))
        }

        let out = (config.lane.spawnPoint - config.castle.position).normalized
        let side = Vec2(-out.y, out.x)
        func lane(_ halfWidth: Double, _ color: UIColor) -> SKShapeNode {
            let far = config.lane.spawnPoint + out * 14
            let near = config.castle.position
            return Shape.polygon([far + side * halfWidth, near + side * halfWidth, near - side * halfWidth, far - side * halfWidth]
                .map { IsoProjection.point($0) }, fill: color)
        }
        layers.append(lane(config.lane.halfWidth + 0.75, Theme.laneEdge))
        layers.append(lane(config.lane.halfWidth + 0.5, Theme.lane))

        let yardMin = Vec2(config.castle.position.x - 1.8, config.castle.position.y - 1.8)
        let yardMax = config.walkableMax + Vec2(0.3, 0.3)
        layers.append(diamond(from: yardMin, to: yardMax, color: Theme.yard))

        let field = config.field
        let fieldEnd = field.origin + Vec2(field.width, field.depth)
        layers.append(diamond(from: field.origin - Vec2(0.2, 0.2), to: fieldEnd + Vec2(0.2, 0.2), color: Theme.soil))
        for row in stride(from: 0.5, to: field.depth, by: 1) {
            let start = field.origin + Vec2(0.1, row)
            let end = field.origin + Vec2(field.width - 0.1, row)
            layers.append(Shape.line([IsoProjection.point(start), IsoProjection.point(end)], color: Theme.furrow, width: 5))
        }

        let ground = Shape.group(layers)
        ground.zPosition = -1000
        addChild(ground)
    }

    private func placeScenery(_ config: GameConfig, _ baker: TextureBaker) {
        let bushes: [(Vec2, CGFloat)] = [
            (Vec2(1.5, 7.5), 1.1), (Vec2(4, 9.5), 0.8), (Vec2(8, 1.4), 1), (Vec2(10.8, 4.6), 0.85),
            (Vec2(-1, 4.5), 0.9), (Vec2(4, -1.6), 1.1), (Vec2(5.4, 13.2), 1.1), (Vec2(14.5, 5), 1.15),
            (Vec2(5.6, 17.5), 0.9), (Vec2(18, 5.4), 0.8), (Vec2(21, 9), 1.1), (Vec2(8, 21), 1),
            (Vec2(-6, 0), 1), (Vec2(0.5, -6), 0.9)
        ]
        for (ground, size) in bushes {
            add(baker.sprite("bush.\(size)") { SpriteFactory.bush(size) }, at: ground)
        }

        // Fence along the two near edges of the yard.
        let edge = config.walkableMax + Vec2(0.3, 0.3)
        for step in stride(from: 0.0, through: 12, by: 0.75) {
            add(baker.sprite("post", draw: SpriteFactory.fencePost), at: Vec2(edge.x, edge.y - step))
            add(baker.sprite("post", draw: SpriteFactory.fencePost), at: Vec2(edge.x - step, edge.y))
        }
        for (start, end) in [(Vec2(edge.x, edge.y - 12), edge), (Vec2(edge.x - 12, edge.y), edge)] {
            let rail = Shape.line([IsoProjection.point(start, height: 11), IsoProjection.point(end, height: 11)],
                                  color: Theme.fence.shaded(0.85), width: 4)
            // Rails sit just outside the walkable area, so nothing ever stands in front of them.
            rail.zPosition = IsoProjection.depth(edge)
            addChild(rail)
        }
    }

    private func add(_ sprite: SKSpriteNode, at ground: Vec2) {
        sprite.position = IsoProjection.point(ground)
        sprite.zPosition = IsoProjection.depth(ground)
        addChild(sprite)
    }

    private func diamond(from low: Vec2, to high: Vec2, color: UIColor) -> SKShapeNode {
        Shape.polygon([low, Vec2(high.x, low.y), high, Vec2(low.x, high.y)].map { IsoProjection.point($0) }, fill: color)
    }
}
