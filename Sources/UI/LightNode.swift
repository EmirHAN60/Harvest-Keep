import SpriteKit

/// Light over the whole view: warm sun from the top left, a darker foot, and a tint per skin tier.
@MainActor
final class LightNode: SKNode {
    private let tint: SKSpriteNode
    private var shownTier = -1

    init(size: CGSize) {
        let cover = CGSize(width: size.width * 1.1, height: size.height * 1.1)
        tint = SKSpriteNode(color: .clear, size: cover)
        super.init()
        let sun = SKSpriteNode(texture: Self.sunlight, size: cover)
        addChild(sun)
        tint.zPosition = 1
        addChild(tint)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Light is created in code")
    }

    func show(tier: Int) {
        guard tier != shownTier else { return }
        shownTier = tier
        // Tiers after the last one repeat the later moods.
        let art = SkinTier(index: tier, side: .ally).art
        tint.color = Theme.ambience[art]
    }

    private static let sunlight = Shape.gradientTexture(size: CGSize(width: 64, height: 128)) { context, space in
        let colors = [
            UIColor(hex: 0xFFF3C4, alpha: 0.26).cgColor, UIColor(hex: 0xFFF3C4, alpha: 0).cgColor, UIColor(hex: 0x1B2350, alpha: 0.2).cgColor
        ]
        guard let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 0.5, 1]) else { return }
        context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 64, y: 128), options: [])
    }
}
