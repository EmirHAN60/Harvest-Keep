import SpriteKit

/// The map: grass, enemy lane and scenery, plus the farm yard that grows with the field.
@MainActor
final class GroundNode: SKNode {
    private let config: GameConfig
    private let baker: TextureBaker
    private let sails: SKSpriteNode
    private var scenery: [(sprite: SKSpriteNode, ground: Vec2)] = []
    private var yard: SKNode?
    private var roads: [SKNode] = []
    private var puddles: [SKNode] = []
    private var openRoads: [Road] = []
    private var towers: [Vec2] = []
    /// Trees and the windmill, with their height.
    private(set) var covers: [(cover: Cover, height: CGFloat)] = []
    private var yardEdge = Vec2.zero
    private var time: CGFloat = 0
    private var clouds: [SKSpriteNode] = []
    private static let windmill = Vec2(-1.6, 2.4)

    init(simulation: GameSimulation, baker: TextureBaker) {
        config = simulation.config
        self.baker = baker
        sails = baker.sprite("sails", finish: .building, draw: SpriteFactory.sails)
        super.init()
        drawLand()
        roads = config.lane.roads.enumerated().map { drawRoad($1, isMain: $0 == 0) }
        addPavedRoad()
        addTexture()
        placePuddles()
        placeScenery()
        placeClouds()
        showYard(side: simulation.fieldSide)
        show(roads: Array(simulation.openRoads), towers: simulation.towers)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("The ground is created in code")
    }

    func update(_ dt: CGFloat, rain: Double) {
        time += dt
        for (index, puddle) in puddles.enumerated() {
            puddle.isHidden = rain <= 0
            puddle.alpha = CGFloat(rain) * (0.75 + sin(time * 2.2 + CGFloat(index) * 1.7) * 0.25)
        }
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

        yardEdge = edge
        clearScenery()
    }

    /// Shows the roads that are open now and clears trees off them and away from the towers.
    func show(roads open: [Road], towers built: [Tower]) {
        openRoads = open
        towers = built.map(\.position)
        for (index, road) in roads.enumerated() { road.isHidden = index >= open.count }
        clearScenery()
    }

    private func clearScenery() {
        for item in scenery {
            let isInside = item.ground.x > yardMin.x && item.ground.y > yardMin.y
                && item.ground.x < yardEdge.x + 1 && item.ground.y < yardEdge.y + 1
            item.sprite.isHidden = isInside || openRoads.contains { $0.covers(item.ground, margin: 0.9) }
                || towers.contains { ($0 - item.ground).length < 1.3 }
        }
    }

    private var yardMin: Vec2 { config.walkableMin - Vec2(0.4, 0.4) }

    // MARK: Land

    private func drawLand() {
        var layers: [SKNode] = []
        for patch in [Vec2(3, 10), Vec2(11, 2), Vec2(2, 16), Vec2(17, 5), Vec2(22, 12), Vec2(10, 23), Vec2(23, 20), Vec2(28, 27), Vec2(4, 24), Vec2(-4, 6)] {
            layers.append(Shape.soft(width: 300, height: 136, color: Theme.grassPatch, alpha: 0.9, at: IsoProjection.point(patch)))
        }
        for patch in [Vec2(6, 3), Vec2(1, 12), Vec2(20, 6), Vec2(6, 21), Vec2(27, 18), Vec2(16, 27)] {
            layers.append(Shape.soft(width: 230, height: 100, color: Theme.grass.shaded(1.16), alpha: 0.8, at: IsoProjection.point(patch)))
        }

        layers += drawPond(at: IsoProjection.point(Vec2(-0.6, 13.4)))
        let land = Shape.group(layers)
        land.zPosition = -1000
        addChild(land)
    }

    private func drawRoad(_ road: Road, isMain: Bool) -> SKNode {
        let half = road.halfWidth
        func strip(from left: Double, to right: Double, color: UIColor) -> SKNode {
            // Both ends run on: the near one under the yard, the far one off the screen.
            let far = road.spawnPoint + road.outward * 24, near = road.endPoint - road.outward * 3
            return Shape.polygon([far + road.sideways * left, near + road.sideways * left, near + road.sideways * right, far + road.sideways * right]
                .map { IsoProjection.point($0) }, fill: color)
        }
        var layers = [
            strip(from: -half - 0.9, to: half + 0.9, color: Theme.grassPatch.shaded(0.88)),
            strip(from: -half - 0.75, to: half + 0.75, color: Theme.laneEdge),
            strip(from: -half - 0.5, to: half + 0.5, color: Theme.lane)
        ]
        let rut = half * 0.53
        for center in [-rut, rut] { layers.append(strip(from: center - 0.16, to: center + 0.16, color: Theme.laneEdge.withAlphaComponent(0.55))) }

        // Pebbles, spread by a fixed pattern so every run looks the same.
        for index in 0..<(isMain ? 46 : 28) {
            let across = Double((index * 29) % 41) / 41 * (half * 2) - half
            let spot = IsoProjection.point(road.endPoint + road.outward * (Double(index) * 0.42 + 1) + road.sideways * across)
            let size = CGFloat(3 + (index * 7) % 5)
            let color = index % 3 == 0 ? Theme.rock : Theme.laneEdge
            layers.append(Shape.ellipse(width: size, height: size * 0.55, fill: color.withAlphaComponent(0.8), at: spot))
        }
        let node = Shape.group(layers)
        // Side roads run into the main road from below.
        node.zPosition = isMain ? -997 : -999
        addChild(node)
        return node
    }

    /// A clean paved road from the end of the main road to the castle gate, along the way the enemies walk.
    /// Its curb and slabs follow one curve, so nothing looks scattered.
    private func addPavedRoad() {
        let main = config.lane.main, gate = config.castle.gate
        let curve = [main.endPoint + main.outward * 1.8, main.endPoint - main.outward * 1.9, gate + Vec2(2.1, 0), gate - Vec2(0.35, 0)]
        func center(_ t: Double) -> Vec2 {
            let u = 1 - t
            let start = curve[0] * (u * u * u) + curve[1] * (3 * t * u * u)
            return start + curve[2] * (3 * t * t * u) + curve[3] * (t * t * t)
        }
        let steps = 40
        func direction(_ t: Double) -> Vec2 { (center(min(1, t + 0.01)) - center(max(0, t - 0.01))).normalized }
        let rows: [(center: Vec2, across: Vec2, turn: Double, inner: Double)] = (0...steps).map { index in
            let t = Double(index) / Double(steps), along = direction(t)
            // The road narrows a little towards the gate.
            let half = 0.95 - 0.35 * t
            // The inside of the bend is narrower where it is tight, so the slabs never run into each other.
            let before = direction(max(0, t - 0.02)), after = direction(min(1, t + 0.02))
            let turn = before.x * after.y - before.y * after.x
            let radius = (center(min(1, t + 0.02)) - center(max(0, t - 0.02))).length / max(abs(turn), 0.0001)
            return (center(t), Vec2(-along.y, along.x) * half, turn, min(1, max(0.3, radius - 0.12) / (1.3 * half)))
        }
        func spot(_ row: Int, _ side: Double) -> CGPoint {
            let place = rows[row]
            return IsoProjection.point(place.center + place.across * (side * place.turn > 0 ? side * place.inner : side))
        }
        func ribbon(_ side: Double, drop: CGFloat = 0, _ color: UIColor) -> SKNode {
            let edge = (0...steps).map { spot($0, -side) } + (0...steps).reversed().map { spot($0, side) }
            return Shape.polygon(edge.map { CGPoint(x: $0.x, y: $0.y - drop) }, fill: color)
        }

        // Large slabs in two even rows, and a curb of cut stones on both sides.
        var joints: [(CGPoint, CGPoint)] = [], curbs: [(CGPoint, CGPoint)] = []
        for row in stride(from: 2, to: steps, by: 4) {
            joints.append((spot(row, -0.93), spot(row, 0)))
            joints.append((spot(row + 2, 0), spot(row + 2, 0.93)))
        }
        for row in stride(from: 0, to: steps, by: 2) {
            for side in [-1.06, 1.06] { curbs.append((spot(row, side * 0.965), spot(row, side * 1.035))) }
        }
        let road = Shape.group([
            ribbon(1.3, drop: 3, Theme.laneEdge.shaded(0.8).withAlphaComponent(0.55)),
            ribbon(1.16, drop: 2.5, Theme.curb.shaded(0.62)),
            ribbon(1.16, Theme.curb),
            ribbon(0.96, Theme.paving.shaded(0.72)),
            ribbon(0.93, Theme.paving),
            Shape.line((0...steps).map { spot($0, 0) }, color: Theme.outline.withAlphaComponent(0.28), width: 1.4),
            Shape.lines(joints, color: Theme.outline.withAlphaComponent(0.28), width: 1.4),
            Shape.lines(curbs, color: Theme.outline.withAlphaComponent(0.3), width: 1.2)
        ])
        // Above the yard, below everything that stands on the ground.
        road.zPosition = -960
        addChild(road)
    }

    /// Fine specks over grass, soil and roads.
    private func addTexture() {
        guard let grain = Grain.coarse else { return }
        let size = CGSize(width: grain.width, height: grain.height)
        let tiles = SKTileGroup(tileDefinition: SKTileDefinition(texture: SKTexture(cgImage: grain), size: size))
        let map = SKTileMapNode(tileSet: SKTileSet(tileGroups: [tiles]), columns: 14, rows: 14, tileSize: size, fillWith: tiles)
        map.position = CGPoint(x: 0, y: -500)
        map.zPosition = -940
        map.alpha = 0.085
        addChild(map)
    }

    /// Water that collects on rainy evenings and mirrors the sky.
    private func placePuddles() {
        let spots: [(Vec2, CGFloat)] = [(Vec2(8.2, 5.2), 1), (Vec2(6.0, 4.6), 0.8), (Vec2(10.6, 9.6), 0.9), (Vec2(8.9, 12.9), 1.1), (Vec2(12.0, 7.2), 0.7),
                               (Vec2(4.6, 2.0), 0.9), (Vec2(16.4, 9.2), 1.0), (Vec2(10.4, 14.2), 0.8)]
        for (ground, size) in spots {
            let puddle = Shape.group([
                Shape.ellipse(width: 74 * size, height: 34 * size, fill: Theme.puddle.withAlphaComponent(0.34)),
                Shape.ellipse(width: 44 * size, height: 15 * size, fill: Theme.puddle.withAlphaComponent(0.42), at: CGPoint(x: -6 * size, y: 4 * size)),
                Shape.ellipse(width: 22 * size, height: 3.5 * size, fill: UIColor.white.withAlphaComponent(0.6), at: CGPoint(x: -8 * size, y: 6 * size))
            ])
            puddle.position = IsoProjection.point(ground)
            puddle.zPosition = -930
            puddle.isHidden = true
            addChild(puddle)
            puddles.append(puddle)
        }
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
                let post = baker.sprite("post", finish: .building, draw: SpriteFactory.fencePost)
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
        for (ground, size) in bushes { add(baker.sprite("bush.\(size)", finish: .plant) { SpriteFactory.bush(size) }, at: ground) }
        for ground in [Vec2(3.9, 7.4), Vec2(10.8, 4.1), Vec2(5.6, -0.6), Vec2(-0.8, 6.6), Vec2(16.4, 4.6), Vec2(3.4, 15.6), Vec2(12.5, 3.2),
                       Vec2(-3, 3.4), Vec2(3, -4), Vec2(24.5, 10.5), Vec2(6.2, 22.5), Vec2(4.9, 19.6), Vec2(20.5, 5)] {
            add(baker.sprite("pine", finish: .plant, draw: SpriteFactory.pine), at: ground, coverHeight: 70)
        }
        for ground in [Vec2(5.2, 8.7), Vec2(13.2, 4.4), Vec2(2.9, 5.2), Vec2(20.2, 21.6), Vec2(22, 7.4), Vec2(7, 24.8)] {
            add(baker.sprite("rock", finish: .building, draw: SpriteFactory.rock), at: ground)
        }
        for ground in [Vec2(5.9, 14.6), Vec2(5.7, 15.5)] { add(baker.sprite("hay", finish: .building, draw: SpriteFactory.hayBale), at: ground) }

        // Torches light both sides of the enemy lane.
        let main = config.lane.main, end = main.endPoint
        let side = main.sideways * (main.halfWidth + 0.95)
        for distance in stride(from: 4.0, through: 13, by: 3) {
            for flank in [side, side * -1] {
                add(baker.sprite("torch", finish: .building, draw: SpriteFactory.torch), at: end + main.outward * distance + flank)
            }
        }

        // Grass tufts and flowers in a fixed scatter that keeps the lane and the first yard free.
        for index in 0..<150 {
            let ground = Vec2(Double((index * 47) % 331) / 10 - 5, Double((index * 83) % 337) / 10 - 5)
            let isOnLane = abs(ground.x - ground.y - end.x + end.y) < 3.6 && ground.x < 11
            let isInYard = ground.x > yardMin.x && ground.y > yardMin.y && ground.x < 19.5 && ground.y < 19.5
            guard !isOnLane, !isInYard else { continue }
            let variant = index % 9
            add(baker.sprite("tuft.\(variant)") { SpriteFactory.tuft(variant) }, at: ground)
        }

        let windmill = add(baker.sprite("windmill", finish: .building, draw: SpriteFactory.windmill), at: Self.windmill, coverHeight: 115)
        sails.position = CGPoint(x: 0, y: 90)
        sails.zPosition = 0.5
        windmill.addChild(sails)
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

    /// Things with a `coverHeight` turn see-through while somebody is behind them.
    @discardableResult
    private func add(_ sprite: SKSpriteNode, at ground: Vec2, coverHeight: CGFloat? = nil) -> SKSpriteNode {
        sprite.position = IsoProjection.point(ground)
        sprite.zPosition = IsoProjection.depth(ground)
        addChild(sprite)
        scenery.append((sprite, ground))
        if let coverHeight { covers.append((Cover(sprite, at: ground, halfWidth: coverHeight * 0.35), coverHeight)) }
        return sprite
    }

    private func diamond(from low: Vec2, to high: Vec2, color: UIColor) -> SKShapeNode {
        Shape.polygon([low, Vec2(high.x, low.y), high, Vec2(low.x, high.y)].map { IsoProjection.point($0) }, fill: color)
    }
}
