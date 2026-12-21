import CoreGraphics

/// Converts between ground tiles and screen points for the 2.5D camera.
enum IsoProjection {
    static let halfTileWidth: CGFloat = 32
    static let halfTileHeight: CGFloat = 18.5

    static func point(_ ground: Vec2, height: CGFloat = 0) -> CGPoint {
        CGPoint(
            x: CGFloat(ground.x - ground.y) * halfTileWidth,
            y: -CGFloat(ground.x + ground.y) * halfTileHeight + height
        )
    }

    /// Things lower on the screen are closer to the camera and draw on top.
    static func depth(_ ground: Vec2) -> CGFloat {
        CGFloat(ground.x + ground.y) * 10
    }

    /// Turns a joystick push into a ground direction, keeping its strength.
    static func groundDirection(fromScreen push: CGVector) -> Vec2 {
        let a = Double(push.dx / halfTileWidth)
        let b = Double(-push.dy / halfTileHeight)
        let strength = Double((push.dx * push.dx + push.dy * push.dy).squareRoot())
        return Vec2((a + b) / 2, (b - a) / 2).normalized * min(strength, 1)
    }
}
