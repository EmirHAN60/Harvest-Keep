import SpriteKit

/// Procedural artwork for props. Replace a function body to reskin that prop.
@MainActor
enum SpriteFactory {
    static func crop(ripe: Bool) -> SKNode {
        let stem = ripe ? Theme.cropRipe : Theme.cropYoung
        let tip = ripe ? Theme.cropTip : Theme.cropYoung.shaded(1.2)
        var parts: [SKNode] = [Shape.ellipse(width: 22, height: 9, fill: stem.shaded(0.6))]
        let blades: [(x: CGFloat, lean: CGFloat, height: CGFloat)] = [(-8, -4, 19), (7, 5, 20), (-3, -1, 25), (3, 2, 23), (0, -5, 16)]
        for blade in blades {
            let top = CGPoint(x: blade.x + blade.lean, y: blade.height)
            parts.append(Shape.polygon([CGPoint(x: blade.x - 3, y: 0), CGPoint(x: blade.x + 3, y: 0), top], fill: stem))
            if ripe { parts.append(Shape.ellipse(width: 5, height: 9, fill: tip, at: CGPoint(x: top.x, y: top.y - 2))) }
        }
        return Shape.group(parts)
    }

    static func bundle() -> SKNode {
        let size = Vec2(0.5, 0.34)
        return Shape.group([
            Shape.box(size: size, height: 7, color: Theme.bundle),
            Shape.box(size: Vec2(0.12, 0.35), height: 7.3, color: Theme.bundleBand)
        ])
    }

    static func machine() -> SKNode {
        Shape.group([
            Shape.box(size: Vec2(2, 1.7), height: 8, color: Theme.stone),
            Shape.box(center: Vec2(-0.25, 0), size: Vec2(1.3, 1.35), height: 42, base: 8, color: Theme.machine),
            Shape.box(center: Vec2(-0.25, 0), size: Vec2(1.42, 1.47), height: 5, base: 50, color: Theme.machineAccent),
            Shape.box(center: Vec2(-0.25, 0), size: Vec2(0.7, 0.7), height: 13, base: 55, color: Theme.machine.shaded(1.15)),
            Shape.box(center: Vec2(0.72, 0), size: Vec2(0.55, 0.8), height: 14, base: 8, color: Theme.coin)
        ])
    }

    static func castle(level: Int) -> SKNode {
        let wall: CGFloat = 38 + CGFloat(level) * 2
        let keep: CGFloat = 74 + CGFloat(level) * 4
        var parts: [SKNode] = [
            Shape.ellipse(width: 200, height: 112, fill: Theme.shadow),
            tower(at: Vec2(-1, -1), height: wall + 14),
            Shape.box(size: Vec2(2.1, 2.1), height: wall, color: Theme.stone),
            tower(at: Vec2(-1, 1), height: wall + 14),
            tower(at: Vec2(1, -1), height: wall + 14),
            Shape.box(size: Vec2(1.15, 1.15), height: keep - wall, base: wall, color: Theme.stone.shaded(1.06)),
            roof(half: 0.72, base: keep, height: 34),
            Shape.line([CGPoint(x: 0, y: keep + 32), CGPoint(x: 0, y: keep + 56)], color: Theme.wood, width: 2.5)
        ]
        let flag = Theme.flags[(level - 1) % Theme.flags.count]
        parts.append(Shape.polygon([
            CGPoint(x: 1, y: keep + 56), CGPoint(x: 22, y: keep + 49), CGPoint(x: 1, y: keep + 42)
        ], fill: flag))
        parts.append(tower(at: Vec2(1, 1), height: wall + 14))
        return Shape.group(parts)
    }

    static func bush(_ size: CGFloat) -> SKNode {
        Shape.group([
            Shape.ellipse(width: 62 * size, height: 30 * size, fill: Theme.shadow),
            Shape.roundedRect(CGRect(x: -4 * size, y: 0, width: 8 * size, height: 18 * size), radius: 2, fill: Theme.trunk),
            Shape.ellipse(width: 58 * size, height: 48 * size, fill: Theme.leaf.shaded(0.85), at: CGPoint(x: 0, y: 32 * size)),
            Shape.ellipse(width: 46 * size, height: 36 * size, fill: Theme.leaf, at: CGPoint(x: -4 * size, y: 38 * size)),
            Shape.ellipse(width: 22 * size, height: 15 * size, fill: Theme.leaf.shaded(1.2), at: CGPoint(x: -10 * size, y: 45 * size))
        ])
    }

    static func fencePost() -> SKNode {
        Shape.box(size: Vec2(0.2, 0.2), height: 17, color: Theme.fence)
    }

    static func arrow() -> SKNode {
        Shape.group([
            Shape.line([CGPoint(x: -9, y: 0), CGPoint(x: 7, y: 0)], color: Theme.wood, width: 2.5),
            Shape.polygon([CGPoint(x: 12, y: 0), CGPoint(x: 5, y: 4), CGPoint(x: 5, y: -4)], fill: Theme.steel)
        ])
    }

    static func coin() -> SKNode {
        Shape.group([
            Shape.ellipse(width: 18, height: 18, fill: Theme.coinDark),
            Shape.ellipse(width: 14, height: 14, fill: Theme.coin),
            Shape.roundedRect(CGRect(x: -1.5, y: -4, width: 3, height: 8), radius: 1.5, fill: Theme.coinDark)
        ])
    }

    static func dot() -> SKNode {
        Shape.ellipse(width: 10, height: 10, fill: .white)
    }

    static func slash() -> SKNode {
        let path = CGMutablePath()
        path.addArc(center: .zero, radius: 32, startAngle: -0.9, endAngle: 0.9, clockwise: false)
        path.addQuadCurve(to: CGPoint(x: 32 * cos(-0.9), y: 32 * sin(-0.9)), control: CGPoint(x: 26, y: 0))
        path.closeSubpath()
        let shape = SKShapeNode(path: path)
        shape.fillColor = UIColor(hex: 0xFFF6C8, alpha: 0.9)
        shape.strokeColor = .clear
        shape.lineWidth = 0
        return shape
    }

    static func guideArrow() -> SKNode {
        Shape.polygon([
            CGPoint(x: 18, y: 0), CGPoint(x: 0, y: 14), CGPoint(x: 0, y: 6), CGPoint(x: -14, y: 6),
            CGPoint(x: -14, y: -6), CGPoint(x: 0, y: -6), CGPoint(x: 0, y: -14)
        ], fill: Theme.guide, stroke: .white, lineWidth: 2.5)
    }

    private static func tower(at center: Vec2, height: CGFloat) -> SKNode {
        Shape.group([
            Shape.box(center: center, size: Vec2(0.62, 0.62), height: height, color: Theme.stone.shaded(0.97)),
            Shape.box(center: center, size: Vec2(0.78, 0.78), height: 8, base: height, color: Theme.stone.shaded(1.08))
        ])
    }

    private static func roof(half: Double, base: CGFloat, height: CGFloat) -> SKNode {
        let left = IsoProjection.point(Vec2(-half, half), height: base)
        let front = IsoProjection.point(Vec2(half, half), height: base)
        let right = IsoProjection.point(Vec2(half, -half), height: base)
        let peak = CGPoint(x: 0, y: base + height)
        return Shape.group([
            Shape.polygon([left, front, peak], fill: Theme.roof),
            Shape.polygon([front, right, peak], fill: Theme.roof.shaded(0.78))
        ])
    }
}
