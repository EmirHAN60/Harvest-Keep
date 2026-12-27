import SpriteKit

/// The drop-off zone, its pile of waiting bundles and the machine that turns them into coins.
@MainActor
final class StationNode: SKNode {
    private let machine: SKSpriteNode
    private let idleZone: SKNode
    private let activeZone: SKNode
    private var pile: [SKSpriteNode] = []
    private var time: CGFloat = 0

    init(config: StationConfig, baker: TextureBaker) {
        machine = baker.sprite("machine", finish: .building, draw: SpriteFactory.machine)
        idleZone = StationNode.zone(config, color: .white)
        activeZone = StationNode.zone(config, color: Theme.positive)
        super.init()

        machine.position = IsoProjection.point(config.machinePosition)
        machine.zPosition = IsoProjection.depth(config.machinePosition)
        addChild(machine)
        for zone in [idleZone, activeZone] {
            zone.position = IsoProjection.point(config.dropZoneCenter)
            zone.zPosition = -900
            addChild(zone)
        }

        // The pile sits at the back of the zone, four bundles per layer.
        for index in 0..<24 {
            let bundle = baker.sprite("bundle", finish: .figure, draw: SpriteFactory.bundle)
            let column = Double(index % 2), row = Double((index / 2) % 2)
            let ground = config.dropZoneCenter + Vec2(-0.55 + column * 0.62, -0.5 + row * 0.45)
            bundle.position = IsoProjection.point(ground, height: CGFloat(index / 4) * 8)
            bundle.zPosition = IsoProjection.depth(config.dropZoneCenter + Vec2(-0.5, -0.5)) + CGFloat(index) * 0.01
            bundle.setScale(1.15)
            bundle.isHidden = true
            addChild(bundle)
            pile.append(bundle)
        }
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Stations are created in code")
    }

    func update(_ dt: CGFloat, queue: Int, isHeroInside: Bool) {
        time += dt
        for (index, bundle) in pile.enumerated() { bundle.isHidden = index >= queue }
        idleZone.isHidden = isHeroInside
        activeZone.isHidden = !isHeroInside
        activeZone.setScale(1 + sin(time * 10) * 0.03)
        machine.yScale = queue > 0 ? 1 + sin(time * 32) * 0.03 : 1
    }

    private static func zone(_ config: StationConfig, color: UIColor) -> SKNode {
        let half = config.dropZoneHalfSize
        let corners = [Vec2(-half, -half), Vec2(half, -half), Vec2(half, half), Vec2(-half, half)]
        var parts: [SKNode] = [Shape.polygon(corners.map { IsoProjection.point($0) }, fill: color.withAlphaComponent(0.18))]
        let dashes = 5
        for index in corners.indices {
            let start = corners[index], end = corners[(index + 1) % corners.count]
            for dash in 0..<dashes {
                let from = start + (end - start) * (Double(dash) / Double(dashes))
                let to = start + (end - start) * ((Double(dash) + 0.6) / Double(dashes))
                parts.append(Shape.line([IsoProjection.point(from), IsoProjection.point(to)], color: color, width: 3.5))
            }
        }
        return Shape.group(parts)
    }
}
