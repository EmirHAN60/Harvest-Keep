import SpriteKit

/// Two layers that move at another speed than the ground when the camera travels: broad meadows below everything,
/// and a few blurred leaves close to the camera. Add it to the world.
@MainActor
final class ParallaxNode: SKNode {
    private let far = SKNode()
    private let near = SKNode()
    private var leaves: [(sprite: SKSpriteNode, home: CGPoint, phase: CGFloat)] = []
    private var time: CGFloat = 0
    /// How much of the camera's way each layer shares with the ground: below 1 it seems further away, above 1 closer.
    private static let farSpeed: CGFloat = 0.72
    private static let nearSpeed: CGFloat = 1.35

    init(baker: TextureBaker) {
        super.init()
        far.zPosition = -1010
        near.zPosition = 885
        addChild(far)
        addChild(near)

        // A fixed scatter, so every run looks the same.
        for index in 0..<26 {
            let spot = CGPoint(x: CGFloat((index * 397) % 2000) - 1000, y: CGFloat((index * 611) % 2100) - 1500)
            let isLight = index % 2 == 0
            let color = isLight ? Theme.grass.shaded(1.13) : Theme.grassPatch.shaded(0.88)
            let size = CGFloat(300 + (index * 53) % 160)
            far.addChild(Shape.soft(width: size, height: size * 0.46, color: color, alpha: 0.55, at: spot))
        }
        for index in 0..<16 {
            let leaf = baker.sprite("leaf") {
                Shape.group([
                    Shape.soft(width: 34, height: 18, color: Theme.leaf, alpha: 0.75),
                    Shape.soft(width: 20, height: 9, color: Theme.cropTip, alpha: 0.6)
                ])
            }
            let home = CGPoint(x: CGFloat((index * 541) % 1700) - 850, y: CGFloat((index * 367) % 1700) - 1200)
            leaf.alpha = 0.4
            leaf.setScale(0.7 + CGFloat(index % 4) * 0.22)
            leaf.zRotation = CGFloat(index) * 0.9
            near.addChild(leaf)
            leaves.append((leaf, home, CGFloat(index) * 1.3))
        }
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Parallax layers are created in code")
    }

    /// Call every frame with the point the camera looks at.
    func update(_ dt: CGFloat, camera: CGPoint) {
        far.position = CGPoint(x: camera.x * (1 - Self.farSpeed), y: camera.y * (1 - Self.farSpeed))
        near.position = CGPoint(x: camera.x * (1 - Self.nearSpeed), y: camera.y * (1 - Self.nearSpeed))
        time += dt
        for leaf in leaves {
            leaf.sprite.position = CGPoint(x: leaf.home.x + sin(time * 0.5 + leaf.phase) * 26, y: leaf.home.y + cos(time * 0.35 + leaf.phase) * 16)
        }
    }
}
