import SpriteKit

/// Draws the crop grid and animates cutting and regrowth.
@MainActor
final class FieldNode: SKNode {
    private let baker: TextureBaker
    private var crops: [SKSpriteNode] = []
    private var isRipe: [Bool] = []
    private var popRemaining: [CGFloat] = []
    private static let popSeconds: CGFloat = 0.25

    init(simulation: GameSimulation, baker: TextureBaker) {
        self.baker = baker
        super.init()
        for cell in simulation.cellGrowth.indices {
            // A small fixed offset per cell hides the grid.
            let jitter = Vec2(Double((cell * 37) % 11 - 5) * 0.018, Double((cell * 53) % 11 - 5) * 0.018)
            let ground = simulation.cellCenter(cell) + jitter
            let crop = baker.sprite("crop.ripe") { SpriteFactory.crop(ripe: true) }
            crop.position = IsoProjection.point(ground)
            crop.zPosition = IsoProjection.depth(ground)
            addChild(crop)
            crops.append(crop)
            isRipe.append(true)
            popRemaining.append(0)
        }
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Fields are created in code")
    }

    func update(_ dt: CGFloat, simulation: GameSimulation) {
        for cell in crops.indices {
            let growth = simulation.cellGrowth[cell]
            let crop = crops[cell]
            if growth > 0 {
                if isRipe[cell] {
                    isRipe[cell] = false
                    baker.apply("crop.young", to: crop) { SpriteFactory.crop(ripe: false) }
                }
                let progress = CGFloat(1 - growth / simulation.config.field.regrowSeconds)
                crop.isHidden = progress < 0.25
                crop.setScale(0.2 + 0.6 * progress)
            } else if !isRipe[cell] {
                isRipe[cell] = true
                popRemaining[cell] = Self.popSeconds
                baker.apply("crop.ripe", to: crop) { SpriteFactory.crop(ripe: true) }
                crop.isHidden = false
            }
            if popRemaining[cell] > 0 {
                popRemaining[cell] = max(0, popRemaining[cell] - dt)
                crop.setScale(1 + sin(popRemaining[cell] / Self.popSeconds * .pi) * 0.2)
            }
        }
    }
}
