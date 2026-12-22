import SpriteKit

/// The map: grass, enemy lane and scenery, plus the farm yard that grows with the field.
@MainActor
final class GroundNode: SKNode {
    private let config: GameConfig
    private let baker: TextureBaker
    private let sails: SKSpriteNode
    private var scenery: [(sprite: SKSpriteNode, ground: Vec2)] = []
    private var yard: SKNode?
    private var clouds: [SKSpriteNode] = []
    private static let windmill = Vec2(4.7, 11.6)

    init(simulation: GameSimulation, baker: TextureBaker) {
        config = simulation.config
        self.baker = baker
        sails = baker.sprite("sails", draw: SpriteFactory.sails)
        super.init()
        drawLand()
        placeScenery()
        placeClouds()
        showYard(side: simulation.fieldSide)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("The ground is created in code")
    }

    func update(_ dt: CGFloat) {
        sails.zRotation -= dt * 0.7
        for cloud in clouds {
            cloud.position.x += dt * 14
            if cloud.position.x > 900 { cloud.position.x = -900 }
        }
    }

    /// Redraws soil, yard and fence for a field with this side length, and clears trees out of the way.
    func showYard(side: Double) {
        yard?.removeFromParent()
        let newYard = SKNode()
        let edge = config.field.origin + Vec2(side + config.field.margin + 0.3, side + config.field.margin + 0.3)
        let soil = drawSoil(side: side, edge: edge)
        soil.zPosition = -990
        newYard.addChild(soil)
        addFence(to: newYard, edge: edge)
        addChild(newYard)
        yard = newYard

        for item in scenery {
            let isInside = item.ground.x > yardMin.x && item.ground.y > yardMin.y
                && item.ground.x < edge.x + 1 && item.ground.y < edge.y + 1
            item.sprite.isHidden = isInside
        }
    }

    private var yardMin: Vec2 { config.castle.position - Vec2(1.8, 1.8) }

    // MARK: Land

    private func drawLand() {
        var layers: [SKNode] = []
        for patch in [Vec2(3, 10), Vec2(11, 2), Vec2(2, 16), Vec2(17, 5), Vec2(22, 12), Vec2(10, 23), Vec2(23, 20), Vec2(28, 27), Vec2(4, 24), Vec2(-4, 6)] {
            layers.append(Shape.soft(width: 300, height: 136, color: Theme.grassPatch, alpha: 0.9, at: IsoProjection.point(patch)))
        }
        for patch in [Vec2(6, 3), Vec2(1, 12), Vec2(20, 6), Vec2(6, 21), Vec2(27, 18), Vec2(16, 27)] {
            layers.append(Shape.soft(width: 230, height: 100, color: Theme.grass.shaded(1.16), alpha: 0.8, at: IsoProjection.point(patch)))
        }

        let out = (config.lane.spawnPoint - config.castle.position).normalized
        let side = Vec2(-out.y, out.x)
        func strip(from left: Double, to right: Double, color: UIColor) -> SKNode {
            let far = config.lane.spawnPoint + out * 14
            let near = config.castle.position
            return Shape.polygon([far + side * left, near + side * left, near + side * right, far + side * right]
                .map { IsoProjection.point($0) }, fill: color)
        }
        let half = config.lane.halfWidth
        layers.append(strip(from: -half - 0.9, to: half + 0.9, color: Theme.grassPatch.shaded(0.88)))
        layers.append(strip(from: -half - 0.75, to: half + 0.75, color: Theme.laneEdge))
        layers.append(strip(from: -half - 0.5, to: half + 0.5, color: Theme.lane))
        for rut in [-0.8, 0.8] { layers.append(strip(from: rut - 0.16, to: rut + 0.16, color: Theme.laneEdge.withAlphaComponent(0.55))) }

        // Pebbles and footprints, spread by a fixed pattern so every run looks the same.
        for index in 0..<46 {
            let along = Double(index) * 0.42 - 1
            let across = Double((index * 29) % 41) / 41 * (half * 2) - half
            let spot = IsoProjection.point(config.castle.position + out * (along + 2) + side * across)
            let size = CGFloat(5 + (index * 7) % 6)
            let color = index % 3 == 0 ? Theme.rock : Theme.laneEdge
            layers.append(Shape.ellipse(width: size, height: size * 0.55, fill: color.withAlphaComponent(0.8), at: spot))
        }

        layers += drawPond(at: IsoProjection.point(Vec2(1.6, 12.6)))
        let land = Shape.group(layers)
        land.zPosition = -1000
        addChild(land)
    }

    private func drawPond(at center: CGPoint) -> [SKNode] {
        [
            Shape.ellipse(width: 150, height: 78, fill: Theme.laneEdge, at: center),
            Shape.ellipse(width: 136, height: 68, fill: Theme.water, at: CGPoint(x: center.x, y: center.y - 2)),
            Shape.ellipse(width: 92, height: 40, fill: Theme.water.shaded(1.2), at: CGPoint(x: center.x - 10, y: center.y + 6)),
            Shape.ellipse(width: 30, height: 6, fill: UIColor.white.withAlphaComponent(0.7), at: CGPoint(x: center.x - 24, y: center.y + 14)),
            Shape.ellipse(width: 17, height: 9, fill: Theme.leaf, at: CGPoint(x: center.x + 34, y: center.y - 10)),
            Shape.ellipse(width: 6, height: 5, fill: Theme.flowers[2], at: CGPoint(x: center.x + 34, y: center.y - 7))
        ]
    }

    private func drawSoil(side: Double, edge: Vec2) -> SKNode {
        let field = config.field
        let inset = Vec2(0.2, 0.2)
        let end = field.origin + Vec2(side, side)
        var layers: [SKNode] = [
            diamond(from: yardMin - Vec2(0.15, 0.15), to: edge + Vec2(0.15, 0.15), color: Theme.laneEdge),
            diamond(from: yardMin, to: edge, color: Theme.yard),
            diamond(from: field.origin - inset - Vec2(0.12, 0.12), to: end + inset + Vec2(0.12, 0.12), color: Theme.furrow.shaded(0.85)),
            diamond(from: field.origin - inset, to: end + inset, color: Theme.soil)
        ]
        for row in stride(from: 0.5, to: side, by: 0.5) {
            let start = IsoProjection.point(field.origin + Vec2(0.05, row))
            let stop = IsoProjection.point(field.origin + Vec2(side - 0.05, row))
            layers.append(Shape.line([start, stop], color: Theme.furrow, width: 5))
            layers.append(Shape.line([CGPoint(x: start.x, y: start.y + 3.5), CGPoint(x: stop.x, y: stop.y + 3.5)],
                                     color: Theme.soil.shaded(1.18), width: 1.5))
        }
        return Shape.group(layers)
    }

    private func addFence(to parent: SKNode, edge: Vec2) {
        let length = edge.x - yardMin.x
        for step in stride(from: 0.0, through: length, by: 0.75) {
            for ground in [Vec2(edge.x, edge.y - step), Vec2(edge.x - step, edge.y)] {
                let post = baker.sprite("post", draw: SpriteFactory.fencePost)
                post.position = IsoProjection.point(ground)
                post.zPosition = IsoProjection.depth(ground)
                parent.addChild(post)
            }
        }
        for (start, end) in [(Vec2(edge.x, edge.y - length), edge), (Vec2(edge.x - length, edge.y), edge)] {
            for height: CGFloat in [6, 12] {
                let rail = Shape.line([IsoProjection.point(start, height: height), IsoProjection.point(end, height: height)],
                                      color: Theme.fence.shaded(height > 6 ? 0.92 : 0.78), width: 3.5)
                // Rails sit just outside the walkable area, so nothing ever stands in front of them.
                rail.zPosition = IsoProjection.depth(edge)
                parent.addChild(rail)
            }
        }
    }

    // MARK: Scenery

    private func placeScenery() {
        let bushes: [(Vec2, CGFloat)] = [
            (Vec2(1.5, 7.5), 1.1), (Vec2(8, 1.4), 1), (Vec2(-1, 4.5), 0.9), (Vec2(4, -1.6), 1.1), (Vec2(14.5, 5), 1.15),
            (Vec2(5.6, 17.5), 0.9), (Vec2(18, 5.4), 0.8), (Vec2(21, 9), 1.1), (Vec2(8, 21), 1), (Vec2(-6, 0), 1), (Vec2(0.5, -6), 0.9),
            (Vec2(25.5, 13), 1.1), (Vec2(13, 25.5), 1), (Vec2(26, 21), 0.9), (Vec2(20, 26), 1.15), (Vec2(26.5, 27), 1.1)
        ]
        for (ground, size) in bushes { add(baker.sprite("bush.\(size)") { SpriteFactory.bush(size) }, at: ground) }
        for ground in [Vec2(3.9, 7.4), Vec2(10.8, 4.1), Vec2(5.6, -0.6), Vec2(-0.8, 6.6), Vec2(16.4, 4.6), Vec2(3.4, 15.6), Vec2(12.5, 3.2),
                       Vec2(-3, 3.4), Vec2(3, -4), Vec2(24.5, 10.5), Vec2(6.2, 22.5), Vec2(4.9, 19.6), Vec2(20.5, 5)] {
            add(baker.sprite("pine", draw: SpriteFactory.pine), at: ground)
        }
        for ground in [Vec2(5.2, 8.7), Vec2(9.6, 5), Vec2(2.9, 5.2), Vec2(20.2, 21.6), Vec2(22, 7.4), Vec2(7, 24.8)] {
            add(baker.sprite("rock", draw: SpriteFactory.rock), at: ground)
        }
        for ground in [Vec2(5.9, 14.6), Vec2(5.7, 15.5)] { add(baker.sprite("hay", draw: SpriteFactory.hayBale), at: ground) }

        // Torches light both sides of the enemy lane.
        let out = (config.lane.spawnPoint - config.castle.position).normalized
        let side = Vec2(-out.y, out.x) * (config.lane.halfWidth + 1.15)
        for distance in stride(from: 3.4, through: 13, by: 3.2) {
            for flank in [side, side * -1] {
                add(baker.sprite("torch", draw: SpriteFactory.torch), at: config.castle.position + out * distance + flank)
            }
        }

        // Grass tufts and flowers in a fixed scatter that keeps the lane and the first yard free.
        for index in 0..<150 {
            let ground = Vec2(Double((index * 47) % 331) / 10 - 5, Double((index * 83) % 337) / 10 - 5)
            let isOnLane = abs(ground.x - ground.y) < 4.4 && ground.x < 10
            let isInYard = ground.x > yardMin.x && ground.y > yardMin.y && ground.x < 19.5 && ground.y < 19.5
            guard !isOnLane, !isInYard else { continue }
            let variant = index % 9
            add(baker.sprite("tuft.\(variant)") { SpriteFactory.tuft(variant) }, at: ground)
        }

        add(baker.sprite("windmill", draw: SpriteFactory.windmill), at: Self.windmill)
        sails.position = IsoProjection.point(Self.windmill, height: 90)
        sails.zPosition = IsoProjection.depth(Self.windmill) + 0.5
        addChild(sails)
    }

    /// Soft cloud shadows drifting over the land.
    private func placeClouds() {
        for (x, y) in [(-500, -140), (120, -420), (640, -700)] as [(CGFloat, CGFloat)] {
            let cloud = Shape.soft(width: 420, height: 190, alpha: 0.1, at: CGPoint(x: x, y: y))
            cloud.zPosition = 880
            addChild(cloud)
            clouds.append(cloud)
        }
    }

    private func add(_ sprite: SKSpriteNode, at ground: Vec2) {
        sprite.position = IsoProjection.point(ground)
        sprite.zPosition = IsoProjection.depth(ground)
        addChild(sprite)
        scenery.append((sprite, ground))
    }

    private func diamond(from low: Vec2, to high: Vec2, color: UIColor) -> SKShapeNode {
        Shape.polygon([low, Vec2(high.x, low.y), high, Vec2(low.x, high.y)].map { IsoProjection.point($0) }, fill: color)
    }
}
