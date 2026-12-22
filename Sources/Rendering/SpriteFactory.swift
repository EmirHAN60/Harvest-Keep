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
            Shape.soft(width: 176, height: 98),
            Shape.box(size: Vec2(2, 1.7), height: 8, color: Theme.stone),
            Shape.box(center: Vec2(-0.25, 0), size: Vec2(1.3, 1.35), height: 42, base: 8, color: Theme.machine),
            Shape.box(center: Vec2(-0.25, 0), size: Vec2(1.42, 1.47), height: 5, base: 50, color: Theme.machineAccent),
            Shape.box(center: Vec2(-0.25, 0), size: Vec2(0.7, 0.7), height: 13, base: 55, color: Theme.machine.shaded(1.15)),
            Shape.box(center: Vec2(0.72, 0), size: Vec2(0.55, 0.8), height: 14, base: 8, color: Theme.coin),
            machineWindow(),
            Shape.ellipse(width: 20, height: 20, fill: Theme.coinDark, at: CGPoint(x: 11, y: 30)),
            Shape.ellipse(width: 15, height: 15, fill: Theme.coin, at: CGPoint(x: 11, y: 30))
        ])
    }

    /// Glowing window on the machine's left face.
    private static func machineWindow() -> SKNode {
        func corner(_ x: Double, _ z: CGFloat) -> CGPoint { IsoProjection.point(Vec2(x, 0.675), height: z) }
        return Shape.group([
            Shape.polygon([corner(-0.72, 22), corner(-0.02, 22), corner(-0.02, 42), corner(-0.72, 42)], fill: Theme.machineAccent),
            Shape.polygon([corner(-0.65, 25), corner(-0.09, 25), corner(-0.09, 39), corner(-0.65, 39)], fill: Theme.windowLit)
        ])
    }

    static func bush(_ size: CGFloat) -> SKNode {
        Shape.group([
            Shape.soft(width: 78 * size, height: 38 * size),
            Shape.roundedRect(CGRect(x: -4 * size, y: 0, width: 8 * size, height: 18 * size), radius: 2, fill: Theme.trunk),
            Shape.ellipse(width: 58 * size, height: 48 * size, fill: Theme.leaf.shaded(0.85), at: CGPoint(x: 0, y: 32 * size)),
            Shape.ellipse(width: 46 * size, height: 36 * size, fill: Theme.leaf, at: CGPoint(x: -4 * size, y: 38 * size)),
            Shape.ellipse(width: 22 * size, height: 15 * size, fill: Theme.leaf.shaded(1.2), at: CGPoint(x: -10 * size, y: 45 * size)),
            Shape.ellipse(width: 9 * size, height: 6 * size, fill: Theme.leaf.shaded(1.45), at: CGPoint(x: -12 * size, y: 48 * size)),
            Shape.ellipse(width: 5 * size, height: 5 * size, fill: Theme.danger, at: CGPoint(x: 9 * size, y: 30 * size)),
            Shape.ellipse(width: 5 * size, height: 5 * size, fill: Theme.danger, at: CGPoint(x: -17 * size, y: 29 * size))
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

    static func flask() -> SKNode {
        Shape.group([
            Shape.soft(width: 34, height: 34, color: Theme.potion, alpha: 0.6),
            Shape.roundedRect(CGRect(x: -2.5, y: 4, width: 5, height: 9), radius: 1.5, fill: Theme.machineAccent),
            Shape.ellipse(width: 15, height: 15, fill: Theme.potion)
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

    /// Marks the soldier the player steers: a bright ring on the ground and a pointer overhead.
    static func selection() -> SKNode {
        let ring = Shape.ellipse(width: 54, height: 28, fill: Theme.guide.withAlphaComponent(0.35))
        ring.strokeColor = .white
        ring.lineWidth = 3
        let pointer = Shape.polygon([CGPoint(x: -9, y: 78), CGPoint(x: 9, y: 78), CGPoint(x: 0, y: 65)], fill: Theme.guide, stroke: .white, lineWidth: 2)
        pointer.zPosition = 6
        let node = SKNode()
        node.addChild(ring)
        node.addChild(pointer)
        return node
    }

    static func guideArrow() -> SKNode {
        Shape.polygon([
            CGPoint(x: 18, y: 0), CGPoint(x: 0, y: 14), CGPoint(x: 0, y: 6), CGPoint(x: -14, y: 6),
            CGPoint(x: -14, y: -6), CGPoint(x: 0, y: -6), CGPoint(x: 0, y: -14)
        ], fill: Theme.guide, stroke: .white, lineWidth: 2.5)
    }

    // MARK: Scenery

    static func tuft(_ variant: Int) -> SKNode {
        let color = Theme.grassPatch.shaded(variant % 2 == 0 ? 0.86 : 1.12)
        var parts: [SKNode] = [(-5, -4, 9), (0, 1, 13), (5, 5, 8)].map { (x: CGFloat, lean: CGFloat, height: CGFloat) in
            Shape.polygon([CGPoint(x: x - 2.5, y: 0), CGPoint(x: x + 2.5, y: 0), CGPoint(x: x + lean, y: height)], fill: color)
        }
        if variant < Theme.flowers.count {
            parts.append(Shape.ellipse(width: 7, height: 6, fill: Theme.flowers[variant], at: CGPoint(x: 1, y: 13)))
            parts.append(Shape.ellipse(width: 2.6, height: 2.4, fill: Theme.coinDark, at: CGPoint(x: 1, y: 13)))
        }
        return Shape.group(parts)
    }

    static func rock() -> SKNode {
        Shape.group([
            Shape.soft(width: 46, height: 22),
            Shape.polygon([CGPoint(x: -16, y: 0), CGPoint(x: -12, y: 13), CGPoint(x: -1, y: 19), CGPoint(x: 11, y: 14), CGPoint(x: 16, y: 1), CGPoint(x: 2, y: -5)], fill: Theme.rock),
            Shape.polygon([CGPoint(x: -12, y: 13), CGPoint(x: -1, y: 19), CGPoint(x: 11, y: 14), CGPoint(x: 0, y: 10)], fill: Theme.rock.shaded(1.25))
        ])
    }

    static func pine() -> SKNode {
        var parts: [SKNode] = [
            Shape.soft(width: 66, height: 32),
            Shape.roundedRect(CGRect(x: -4, y: 0, width: 8, height: 18), radius: 2, fill: Theme.trunk)
        ]
        let layers: [(y: CGFloat, half: CGFloat, height: CGFloat)] = [(12, 27, 32), (29, 21, 30), (45, 15, 28)]
        for layer in layers {
            let tip = CGPoint(x: 0, y: layer.y + layer.height)
            parts.append(Shape.polygon([CGPoint(x: -layer.half, y: layer.y), CGPoint(x: 0, y: layer.y - 5), CGPoint(x: layer.half, y: layer.y), tip], fill: Theme.leaf.shaded(0.72)))
            parts.append(Shape.polygon([CGPoint(x: -layer.half, y: layer.y), CGPoint(x: 0, y: layer.y - 5), tip], fill: Theme.leaf.shaded(0.95)))
        }
        return Shape.group(parts)
    }

    static func hayBale() -> SKNode {
        Shape.group([
            Shape.soft(width: 60, height: 32),
            Shape.box(size: Vec2(0.8, 0.55), height: 20, color: Theme.bundle),
            Shape.box(center: Vec2(-0.2, 0), size: Vec2(0.07, 0.56), height: 20.4, color: Theme.bundleBand),
            Shape.box(center: Vec2(0.2, 0), size: Vec2(0.07, 0.56), height: 20.4, color: Theme.bundleBand)
        ])
    }

    static func torch() -> SKNode {
        Shape.group([
            Shape.soft(width: 24, height: 12),
            Shape.line([CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 34)], color: Theme.wood, width: 5),
            Shape.soft(width: 50, height: 50, color: Theme.warning, alpha: 0.5, at: CGPoint(x: 0, y: 42)),
            Shape.polygon([CGPoint(x: -6, y: 35), CGPoint(x: 6, y: 35), CGPoint(x: 5, y: 44), CGPoint(x: 0, y: 55), CGPoint(x: -6, y: 44)], fill: Theme.warning),
            Shape.polygon([CGPoint(x: -3, y: 35), CGPoint(x: 3, y: 35), CGPoint(x: 0, y: 47)], fill: Theme.windowLit)
        ])
    }

    static func windmill() -> SKNode {
        Shape.group([
            Shape.soft(width: 120, height: 62),
            Shape.box(size: Vec2(1.1, 1.1), height: 12, color: Theme.rock),
            Shape.polygon([CGPoint(x: -26, y: 14), CGPoint(x: 0, y: 2), CGPoint(x: 0, y: 88), CGPoint(x: -17, y: 92)], fill: Theme.machineAccent),
            Shape.polygon([CGPoint(x: 0, y: 2), CGPoint(x: 26, y: 14), CGPoint(x: 17, y: 92), CGPoint(x: 0, y: 88)], fill: Theme.machineAccent.shaded(0.8)),
            Shape.polygon([CGPoint(x: -23, y: 90), CGPoint(x: 0, y: 81), CGPoint(x: 0, y: 118)], fill: Theme.bundleBand),
            Shape.polygon([CGPoint(x: 0, y: 81), CGPoint(x: 23, y: 90), CGPoint(x: 0, y: 118)], fill: Theme.bundleBand.shaded(0.75)),
            Shape.roundedRect(CGRect(x: -15, y: 44, width: 9, height: 14), radius: 4, fill: Theme.windowDark)
        ])
    }

    /// The windmill's four sails, centered on the hub.
    static func sails() -> SKNode {
        var parts: [SKNode] = []
        for turn in 0..<4 {
            let blade = Shape.group([
                Shape.line([.zero, CGPoint(x: 0, y: 52)], color: Theme.wood, width: 3),
                Shape.roundedRect(CGRect(x: 1, y: 14, width: 13, height: 37), radius: 2, fill: .white)
            ])
            blade.zRotation = CGFloat(turn) * .pi / 2
            parts.append(blade)
        }
        parts.append(Shape.ellipse(width: 11, height: 11, fill: Theme.wood))
        return Shape.group(parts)
    }

    static func gem() -> SKNode {
        Shape.group([
            Shape.polygon([CGPoint(x: -10, y: 3), CGPoint(x: -5, y: 9), CGPoint(x: 5, y: 9), CGPoint(x: 10, y: 3), CGPoint(x: 0, y: -10)],
                          fill: Theme.gem, stroke: Theme.gemDark, lineWidth: 1.5),
            Shape.polygon([CGPoint(x: -5, y: 9), CGPoint(x: 5, y: 9), CGPoint(x: 3.5, y: 3), CGPoint(x: -3.5, y: 3)], fill: Theme.gemLight),
            Shape.polygon([CGPoint(x: -3.5, y: 3), CGPoint(x: 3.5, y: 3), CGPoint(x: 0, y: -9)], fill: Theme.gem.shaded(1.2))
        ])
    }

    static func meteor() -> SKNode {
        Shape.group([
            Shape.soft(width: 64, height: 64, color: Theme.warning, alpha: 0.6),
            Shape.polygon([CGPoint(x: -10, y: 4), CGPoint(x: 8, y: -8), CGPoint(x: 34, y: 62)], fill: Theme.warning),
            Shape.polygon([CGPoint(x: -5, y: 4), CGPoint(x: 6, y: -4), CGPoint(x: 22, y: 42)], fill: Theme.windowLit),
            Shape.ellipse(width: 24, height: 24, fill: UIColor(hex: 0x5B3A33)),
            Shape.ellipse(width: 10, height: 8, fill: Theme.warning, at: CGPoint(x: -3, y: 2))
        ])
    }

    // MARK: Village

    static func cottage(_ variant: Int) -> SKNode {
        let roof = variant == 0 ? Theme.bundleBand : Theme.roof
        func wall(_ u: Double, _ z: CGFloat) -> CGPoint { IsoProjection.point(Vec2(u, 0.5), height: z) }
        func ridge(_ x: Double, _ y: Double, _ z: CGFloat) -> CGPoint { IsoProjection.point(Vec2(x, y), height: z) }
        return Shape.group([
            Shape.soft(width: 122, height: 68),
            Shape.box(size: Vec2(1.36, 1.1), height: 5, color: Theme.rock),
            Shape.box(size: Vec2(1.24, 1.0), height: 26, base: 5, color: Theme.machineAccent),
            Shape.polygon([wall(-0.18, 5), wall(0.14, 5), wall(0.14, 24), wall(-0.18, 24)], fill: Theme.door),
            Shape.polygon([wall(0.28, 14), wall(0.5, 14), wall(0.5, 24), wall(0.28, 24)], fill: Theme.windowLit),
            Shape.polygon([ridge(0.72, 0.62, 29), ridge(0.72, -0.62, 29), ridge(0.72, 0, 56)], fill: Theme.machineAccent.shaded(0.75)),
            Shape.polygon([ridge(-0.72, 0.62, 28), ridge(0.72, 0.62, 28), ridge(0.72, 0, 57), ridge(-0.72, 0, 57)], fill: roof),
            Shape.line([ridge(-0.72, 0, 57), ridge(0.72, 0, 57)], color: roof.shaded(1.25), width: 3)
        ])
    }

    static func well() -> SKNode {
        Shape.group([
            Shape.soft(width: 60, height: 34),
            Shape.box(size: Vec2(0.62, 0.62), height: 13, color: Theme.stone),
            Shape.ellipse(width: 22, height: 12, fill: Theme.water.shaded(0.8), at: CGPoint(x: 0, y: 13)),
            Shape.line([CGPoint(x: -15, y: 8), CGPoint(x: -15, y: 36)], color: Theme.wood, width: 3),
            Shape.line([CGPoint(x: 15, y: 8), CGPoint(x: 15, y: 36)], color: Theme.wood, width: 3),
            Shape.polygon([CGPoint(x: -22, y: 34), CGPoint(x: 22, y: 34), CGPoint(x: 0, y: 48)], fill: Theme.bundleBand)
        ])
    }

    static func watchtower() -> SKNode {
        Shape.group([
            Shape.soft(width: 84, height: 48),
            Shape.box(size: Vec2(0.8, 0.8), height: 58, color: Theme.stone),
            Shape.box(size: Vec2(1.02, 1.02), height: 8, base: 58, color: Theme.stone.shaded(1.08)),
            Shape.roundedRect(CGRect(x: -15, y: 34, width: 6, height: 13), radius: 3, fill: Theme.windowLit),
            Shape.roundedRect(CGRect(x: 9, y: 34, width: 6, height: 13), radius: 3, fill: Theme.windowLit),
            Shape.polygon([CGPoint(x: -34, y: 66), CGPoint(x: 0, y: 50), CGPoint(x: 0, y: 98)], fill: Theme.roof),
            Shape.polygon([CGPoint(x: 0, y: 50), CGPoint(x: 34, y: 66), CGPoint(x: 0, y: 98)], fill: Theme.roof.shaded(0.74))
        ])
    }

    /// One piece of the wall around the village. Level 1 is timber, higher levels are stone.
    static func wall(level: Int) -> SKNode {
        if level == 1 {
            return Shape.group([-0.18, 0.0, 0.18].map { offset -> SKNode in
                let foot = IsoProjection.point(Vec2(offset, -offset))
                return Shape.polygon([
                    CGPoint(x: foot.x - 5, y: foot.y), CGPoint(x: foot.x + 5, y: foot.y), CGPoint(x: foot.x + 5, y: foot.y + 20),
                    CGPoint(x: foot.x, y: foot.y + 27), CGPoint(x: foot.x - 5, y: foot.y + 20)
                ], fill: Theme.trunk.shaded(1.15), stroke: Theme.trunk.shaded(0.7), lineWidth: 1)
            })
        }
        let height: CGFloat = level == 2 ? 24 : 32
        var parts = [Shape.box(size: Vec2(0.56, 0.56), height: height, color: Theme.stone)]
        if level >= 3 { parts.append(Shape.box(size: Vec2(0.3, 0.3), height: 8, base: height, color: Theme.stone.shaded(1.08))) }
        return Shape.group(parts)
    }

    /// Protective dome drawn over the castle.
    static func dome() -> SKNode {
        let color = Theme.color(of: .shield)
        let shape = Shape.ellipse(width: 236, height: 250, fill: color.withAlphaComponent(0.24), at: CGPoint(x: 0, y: 62))
        shape.strokeColor = color
        shape.lineWidth = 4
        return Shape.group([
            shape,
            Shape.ellipse(width: 60, height: 34, fill: UIColor.white.withAlphaComponent(0.35), at: CGPoint(x: -54, y: 142))
        ])
    }
}
