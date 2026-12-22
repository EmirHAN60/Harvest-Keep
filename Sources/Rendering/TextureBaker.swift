import SpriteKit

/// Flattens procedural shapes into textures once, so hundreds of sprites stay cheap to draw.
@MainActor
final class TextureBaker {
    private struct Baked {
        let texture: SKTexture
        let anchor: CGPoint
    }

    private weak var view: SKView?
    private var cache: [String: Baked] = [:]

    init(view: SKView) {
        self.view = view
    }

    /// Returns a sprite whose anchor matches the origin of the drawn shape.
    func sprite(_ key: String, finish: Finish? = nil, draw: @MainActor () -> SKNode) -> SKSpriteNode {
        let baked = baked(key, finish: finish, draw: draw)
        let sprite = SKSpriteNode(texture: baked.texture)
        sprite.anchorPoint = baked.anchor
        return sprite
    }

    /// Swaps the artwork of an existing sprite.
    func apply(_ key: String, to sprite: SKSpriteNode, finish: Finish? = nil, draw: @MainActor () -> SKNode) {
        let baked = baked(key, finish: finish, draw: draw)
        // SpriteKit's `size` includes the node's scale, so resize at scale 1.
        let (xScale, yScale) = (sprite.xScale, sprite.yScale)
        sprite.setScale(1)
        sprite.texture = baked.texture
        sprite.size = baked.texture.size()
        sprite.anchorPoint = baked.anchor
        sprite.xScale = xScale
        sprite.yScale = yScale
    }

    private func baked(_ key: String, finish: Finish?, draw: @MainActor () -> SKNode) -> Baked {
        if let hit = cache[key] { return hit }
        let node = draw()
        let frame = node.calculateAccumulatedFrame()
        guard let texture = view?.texture(from: node), frame.width > 0, frame.height > 0 else {
            return Baked(texture: SKTexture(), anchor: CGPoint(x: 0.5, y: 0.5))
        }
        let result = finish.flatMap { finished(texture, frame: frame, with: $0) }
            ?? Baked(texture: texture, anchor: CGPoint(x: -frame.minX / frame.width, y: -frame.minY / frame.height))
        cache[key] = result
        return result
    }

    private func finished(_ texture: SKTexture, frame: CGRect, with finish: Finish) -> Baked? {
        let picture = texture.cgImage()
        let scale = CGFloat(picture.width) / frame.width
        guard scale > 0, let image = finish.apply(to: picture, scale: scale) else { return nil }
        // The padding is a whole number of pixels, so measure it again in points.
        let pad = CGFloat(image.width - picture.width) / 2 / scale
        return Baked(
            texture: SKTexture(image: UIImage(cgImage: image, scale: scale, orientation: .up)),
            anchor: CGPoint(x: (pad - frame.minX) / (frame.width + pad * 2), y: (pad - frame.minY) / (frame.height + pad * 2))
        )
    }
}
