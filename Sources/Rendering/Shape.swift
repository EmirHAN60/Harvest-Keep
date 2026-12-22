import SpriteKit

/// Small building blocks for procedural art.
@MainActor
enum Shape {
    static func polygon(_ points: [CGPoint], fill: UIColor, stroke: UIColor = .clear, lineWidth: CGFloat = 0) -> SKShapeNode {
        let path = CGMutablePath()
        path.addLines(between: points)
        path.closeSubpath()
        return node(path, fill: fill, stroke: stroke, lineWidth: lineWidth)
    }

    static func line(_ points: [CGPoint], color: UIColor, width: CGFloat) -> SKShapeNode {
        let path = CGMutablePath()
        path.addLines(between: points)
        let shape = node(path, fill: .clear, stroke: color, lineWidth: width)
        shape.lineCap = .round
        shape.lineJoin = .round
        return shape
    }

    static func ellipse(width: CGFloat, height: CGFloat, fill: UIColor, at center: CGPoint = .zero) -> SKShapeNode {
        let rect = CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
        return node(CGPath(ellipseIn: rect, transform: nil), fill: fill)
    }

    static func roundedRect(_ rect: CGRect, radius: CGFloat, fill: UIColor, stroke: UIColor = .clear, lineWidth: CGFloat = 0) -> SKShapeNode {
        let corner = min(radius, min(rect.width, rect.height) / 2)
        let path = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
        return node(path, fill: fill, stroke: stroke, lineWidth: lineWidth)
    }

    /// A box standing on the ground. `size` is in tiles, `height` and `base` in points.
    static func box(center: Vec2 = .zero, size: Vec2, height: CGFloat, base: CGFloat = 0, color: UIColor) -> SKNode {
        let half = size * 0.5
        func corner(_ sx: Double, _ sy: Double, _ z: CGFloat) -> CGPoint {
            IsoProjection.point(center + Vec2(half.x * sx, half.y * sy), height: z)
        }
        let top = base + height
        return group([
            polygon([corner(-1, 1, base), corner(1, 1, base), corner(1, 1, top), corner(-1, 1, top)], fill: color.shaded(0.86)),
            polygon([corner(1, 1, base), corner(1, -1, base), corner(1, -1, top), corner(1, 1, top)], fill: color.shaded(0.7)),
            polygon([corner(-1, -1, top), corner(1, -1, top), corner(1, 1, top), corner(-1, 1, top)], fill: color)
        ])
    }

    /// Stacks nodes so later ones draw on top, including everything nested inside them.
    static func group(_ children: [SKNode]) -> SKNode {
        let parent = SKNode()
        var nextDepth: CGFloat = 0
        for child in children {
            child.zPosition = nextDepth
            parent.addChild(child)
            nextDepth += highestDepth(in: child) + 0.01
        }
        return parent
    }

    /// Highest z position inside `node`, relative to the node itself.
    private static func highestDepth(in node: SKNode) -> CGFloat {
        node.children.reduce(0) { max($0, $1.zPosition + highestDepth(in: $1)) }
    }

    static func label(_ text: String, size: CGFloat, color: UIColor = Theme.text,
                      align: SKLabelHorizontalAlignmentMode = .center) -> SKLabelNode {
        let label = SKLabelNode(fontNamed: Theme.font)
        label.text = text
        label.fontSize = size
        label.fontColor = color
        label.horizontalAlignmentMode = align
        label.verticalAlignmentMode = .center
        return label
    }

    private static func node(_ path: CGPath, fill: UIColor, stroke: UIColor = .clear, lineWidth: CGFloat = 0) -> SKShapeNode {
        let shape = SKShapeNode(path: path)
        shape.fillColor = fill
        shape.strokeColor = stroke
        shape.lineWidth = lineWidth
        // One soft top-to-bottom gradient on every shape gives the whole game consistent lighting.
        if fill != .clear { shape.fillTexture = lightRamp }
        return shape
    }

    /// Blurred contact shadow or glow.
    static func soft(width: CGFloat, height: CGFloat, color: UIColor = .black, alpha: CGFloat = 0.34, at center: CGPoint = .zero) -> SKSpriteNode {
        let sprite = SKSpriteNode(texture: softDisc, color: color, size: CGSize(width: width, height: height))
        sprite.colorBlendFactor = 1
        sprite.alpha = alpha
        sprite.position = center
        return sprite
    }

    /// White fading out towards the edge. Tint it with `color`.
    private static let softDisc = gradientTexture(size: CGSize(width: 128, height: 128)) { context, gradientSpace in
        let colors = [UIColor(white: 1, alpha: 1).cgColor, UIColor(white: 1, alpha: 0.75).cgColor, UIColor(white: 1, alpha: 0).cgColor]
        guard let gradient = CGGradient(colorsSpace: gradientSpace, colors: colors as CFArray, locations: [0, 0.45, 1]) else { return }
        let center = CGPoint(x: 64, y: 64)
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: 64, options: [])
    }

    private static let lightRamp = gradientTexture(size: CGSize(width: 8, height: 64)) { context, gradientSpace in
        let colors = [UIColor(white: 1, alpha: 1).cgColor, UIColor(white: 0.97, alpha: 1).cgColor, UIColor(white: 0.8, alpha: 1).cgColor]
        guard let gradient = CGGradient(colorsSpace: gradientSpace, colors: colors as CFArray, locations: [0, 0.4, 1]) else { return }
        context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 64), options: [])
    }

    static func gradientTexture(size: CGSize, draw: (CGContext, CGColorSpace) -> Void) -> SKTexture {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: size, format: format).image { draw($0.cgContext, CGColorSpaceCreateDeviceRGB()) }
        return SKTexture(image: image)
    }
}

extension SKLabelNode {
    /// Shrinks long translations so they never leave their container.
    func fit(width: CGFloat) {
        setScale(1)
        let current = frame.width
        if current > width { setScale(width / current) }
    }
}
