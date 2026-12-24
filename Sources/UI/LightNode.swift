import SpriteKit

/// Light and weather over the whole view: warm sun from the top left, a tint per skin tier, and rainy evenings.
@MainActor
final class LightNode: SKNode {
    private let tint: SKSpriteNode
    private let night: SKSpriteNode
    private var streaks: [SKSpriteNode] = []
    private let area: CGSize
    private var shownTier = -1

    init(size: CGSize) {
        let cover = CGSize(width: size.width * 1.1, height: size.height * 1.1)
        tint = SKSpriteNode(color: .clear, size: cover)
        night = SKSpriteNode(color: Theme.night, size: cover)
        area = cover
        super.init()
        let sun = SKSpriteNode(texture: Self.sunlight, size: cover)
        addChild(sun)
        tint.zPosition = 1
        addChild(tint)
        night.zPosition = 2
        night.alpha = 0
        addChild(night)
        for _ in 0..<70 {
            let streak = SKSpriteNode(color: Theme.rain, size: CGSize(width: 1.4, height: CGFloat.random(in: 12...22)))
            streak.position = CGPoint(x: CGFloat.random(in: -cover.width / 2...cover.width / 2), y: CGFloat.random(in: -cover.height / 2...cover.height / 2))
            streak.zRotation = Self.slant
            streak.zPosition = 3
            streak.isHidden = true
            addChild(streak)
            streaks.append(streak)
        }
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

    private static let slant: CGFloat = -0.18

    /// `rain` goes from 0, a clear day, to 1, a rainy evening.
    func update(_ dt: CGFloat, rain: Double) {
        night.alpha = CGFloat(rain) * 0.5
        for (index, streak) in streaks.enumerated() {
            streak.isHidden = rain <= 0
            guard rain > 0 else { continue }
            // Two layers: fast near drops and slower, fainter ones behind them.
            let isNear = index % 2 == 0
            let fall = dt * (isNear ? 900 : 640)
            streak.alpha = CGFloat(rain) * (isNear ? 0.42 : 0.24)
            streak.position.y -= fall
            streak.position.x += fall * tan(Self.slant)
            if streak.position.y < -area.height / 2 {
                streak.position = CGPoint(x: CGFloat.random(in: -area.width / 2...area.width / 2 + 90), y: area.height / 2 + CGFloat.random(in: 0...60))
            }
        }
    }

    private static let sunlight = Shape.gradientTexture(size: CGSize(width: 64, height: 128)) { context, space in
        let colors = [
            UIColor(hex: 0xFFF3C4, alpha: 0.26).cgColor, UIColor(hex: 0xFFF3C4, alpha: 0).cgColor, UIColor(hex: 0x1B2350, alpha: 0.2).cgColor
        ]
        guard let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 0.5, 1]) else { return }
        context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 64, y: 128), options: [])
    }
}
