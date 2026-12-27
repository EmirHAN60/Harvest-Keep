import SpriteKit

/// Something tall that turns see-through while a fighter or the farmer is behind it.
@MainActor
struct Cover {
    /// Where one character is right now.
    struct Spot {
        let point: CGPoint
        let depth: CGFloat
    }

    let node: SKNode
    let foot: CGPoint
    let depth: CGFloat
    let halfWidth: CGFloat
    let minimum: CGFloat

    init(_ node: SKNode, at ground: Vec2, halfWidth: CGFloat, minimum: CGFloat = 0.5) {
        self.node = node
        foot = IsoProjection.point(ground)
        depth = IsoProjection.depth(ground)
        self.halfWidth = halfWidth
        self.minimum = minimum
    }

    /// Fades step by step, so nothing flickers when somebody walks past.
    func update(_ dt: CGFloat, height: CGFloat, spots: [Spot]) {
        guard !node.isHidden else { return }
        let isHiding = spots.contains { spot in
            spot.depth < depth && abs(spot.point.x - foot.x) < halfWidth + 8
                && spot.point.y > foot.y && spot.point.y + 20 < foot.y + height
        }
        node.alpha = min(1, max(minimum, node.alpha + (isHiding ? -dt : dt) * 3.6))
    }
}
