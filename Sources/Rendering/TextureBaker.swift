import SpriteKit

/// Something that can be baked: its cache key, its finish and how to draw it.
@MainActor
struct Picture {
    let key: String
    var finish: Finish?
    let draw: @MainActor () -> SKNode
}

/// Flattens procedural shapes into textures once, so hundreds of sprites stay cheap to draw.
@MainActor
final class TextureBaker {
    private struct Baked {
        let texture: SKTexture
        let anchor: CGPoint
    }

    private weak var view: SKView?
    private var cache: [String: Baked] = [:]
    private var upcoming: [Picture] = []
    private var pause: CGFloat = 0
    /// Seconds between two pictures that are baked ahead.
    private static let pauseSeconds: CGFloat = 0.4
    #if DEBUG
    private(set) var bakedCount = 0
    private(set) var bakeSeconds = 0.0
    #endif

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

    func sprite(_ picture: Picture) -> SKSpriteNode { sprite(picture.key, finish: picture.finish, draw: picture.draw) }

    func apply(_ picture: Picture, to sprite: SKSpriteNode) { apply(picture.key, to: sprite, finish: picture.finish, draw: picture.draw) }

    /// Bakes these pictures one by one while the game runs, so nothing stutters when they are needed.
    func prepare(_ pictures: [Picture]) { upcoming = pictures.filter { cache[$0.key] == nil } }

    func update(_ dt: CGFloat) {
        guard !upcoming.isEmpty else { return }
        pause -= dt
        guard pause <= 0 else { return }
        pause = Self.pauseSeconds
        let next = upcoming.removeFirst()
        _ = baked(next.key, finish: next.finish, draw: next.draw)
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
        #if DEBUG
        let start = ProcessInfo.processInfo.systemUptime
        defer {
            bakedCount += 1
            bakeSeconds += ProcessInfo.processInfo.systemUptime - start
        }
        #endif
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
