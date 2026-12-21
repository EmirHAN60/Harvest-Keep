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
    func sprite(_ key: String, draw: @MainActor () -> SKNode) -> SKSpriteNode {
        let baked = baked(key, draw: draw)
        let sprite = SKSpriteNode(texture: baked.texture)
        sprite.anchorPoint = baked.anchor
        return sprite
    }

    /// Swaps the artwork of an existing sprite.
    func apply(_ key: String, to sprite: SKSpriteNode, draw: @MainActor () -> SKNode) {
        let baked = baked(key, draw: draw)
        // SpriteKit's `size` includes the node's scale, so resize at scale 1.
        let (xScale, yScale) = (sprite.xScale, sprite.yScale)
        sprite.setScale(1)
        sprite.texture = baked.texture
        sprite.size = baked.texture.size()
        sprite.anchorPoint = baked.anchor
        sprite.xScale = xScale
        sprite.yScale = yScale
    }

    private func baked(_ key: String, draw: @MainActor () -> SKNode) -> Baked {
        if let hit = cache[key] { return hit }
        let node = draw()
        let frame = node.calculateAccumulatedFrame()
        guard let texture = view?.texture(from: node), frame.width > 0, frame.height > 0 else {
            return Baked(texture: SKTexture(), anchor: CGPoint(x: 0.5, y: 0.5))
        }
        let result = Baked(texture: texture, anchor: CGPoint(x: -frame.minX / frame.width, y: -frame.minY / frame.height))
        cache[key] = result
        return result
    }
}
