import SpriteKit

/// Procedural artwork for props. Replace a function body to reskin that prop.
@MainActor
enum SpriteFactory {
    static func crop(ripe: Bool) -> SKNode {
        let stem = ripe ? Theme.cropRipe : Theme.cropYoung
        var parts: [SKNode] = [Shape.oval(22, 9, stem.shaded(0.6))]
        let blades: [(x: CGFloat, lean: CGFloat, height: CGFloat)] = [(-8, -4, 19), (7, 5, 20), (-3, -1, 25), (3, 2, 23), (0, -5, 16)]
        for blade in blades {
            let x = blade.x + blade.lean, y = blade.height
            parts.append(Shape.poly([(blade.x - 3, 0), (blade.x + 3, 0), (x, y)], stem))
            guard ripe else { continue }
            parts.append(Shape.oval(4.4, 10, Theme.cropTip.shaded(0.86), x, y - 2))
            parts.append(Shape.oval(2, 8, Theme.cropTip, x - 0.8, y - 1))
            parts.append(Shape.stroke([(x, y + 2), (x + blade.lean * 0.3, y + 6)], Theme.cropRipe, 0.8))
        }
        return Shape.group(parts)
    }

    static func bundle() -> SKNode {
        var parts: [SKNode] = [Shape.box(size: Vec2(0.5, 0.34), height: 7, color: Theme.bundle)]
        for along in [-0.17, -0.09, 0.1, 0.18] {
            let straw = [IsoProjection.point(Vec2(along, -0.17), height: 7), IsoProjection.point(Vec2(along, 0.17), height: 7), IsoProjection.point(Vec2(along, 0.17))]
            parts.append(Shape.line(straw, color: Theme.bundle.shaded(0.78), width: 0.8))
        }
        parts.append(Shape.box(size: Vec2(0.12, 0.35), height: 7.3, color: Theme.bundleBand))
        return Shape.group(parts)
    }

    /// The wheat mill: a stone foot, a timber framed hall with a shingle roof, a chimney and a loading bay.
    static func machine() -> SKNode {
        let stoneFoot: [SKNode] = [
            Shape.soft(width: 176, height: 98),
            Shape.box(size: Vec2(2, 1.7), height: 9, color: Theme.stone),
            Shape.stoneRows(halfWidth: 1, halfDepth: 0.85, base: 0, height: 9, step: 9),
            Shape.box(center: Vec2(-0.25, 0), size: Vec2(1.3, 1.36), height: 36, base: 9, color: Theme.machineAccent)
        ]
        let chimney: [SKNode] = [
            Shape.box(center: Vec2(-0.55, -0.2), size: Vec2(0.3, 0.3), height: 36, base: 50, color: Theme.rock),
            Shape.box(center: Vec2(-0.55, -0.2), size: Vec2(0.38, 0.38), height: 4, base: 84, color: Theme.rock.shaded(0.85))
        ]
        let loadingBay: [SKNode] = [
            Shape.box(center: Vec2(0.74, 0), size: Vec2(0.5, 0.8), height: 11, base: 9, color: Theme.wood),
            Shape.box(center: Vec2(0.74, 0), size: Vec2(0.38, 0.66), height: 4, base: 20, color: Theme.coinDark)
        ]
        return Shape.group(stoneFoot + millWalls() + chimney + millRoof() + loadingBay)
    }

    /// Timber frame, lit window and millstone on the two visible walls.
    private static func millWalls() -> [SKNode] {
        func point(_ isLeft: Bool, _ along: Double, _ z: CGFloat) -> CGPoint {
            IsoProjection.point(isLeft ? Vec2(-0.25 + along, 0.68) : Vec2(0.4, along), height: z)
        }
        var parts: [SKNode] = []
        for isLeft in [true, false] {
            func beam(_ from: (Double, CGFloat), _ to: (Double, CGFloat), _ width: CGFloat) {
                parts.append(Shape.line([point(isLeft, from.0, from.1), point(isLeft, to.0, to.1)], color: Theme.trunk, width: width))
            }
            for along in [-0.63, 0, 0.63] { beam((along, 10), (along, 44), 3.2) }
            beam((-0.65, 43), (0.65, 43), 3.2)
            beam((-0.65, 27), (0.65, 27), 2.4)
            beam((-0.6, 28), (0, 42), 2.2)
            beam((0.6, 28), (0, 42), 2.2)
        }
        parts.append(Shape.polygon([point(true, -0.52, 11), point(true, -0.12, 11), point(true, -0.12, 25), point(true, -0.52, 25)],
                                   fill: Theme.windowLit, stroke: Theme.trunk, lineWidth: 2))
        let hub = point(true, 0.32, 18)
        parts.append(Shape.oval(17, 19, Theme.rock.shaded(0.8), hub.x, hub.y))
        parts.append(Shape.oval(13, 15, Theme.rock, hub.x - 1, hub.y + 0.5))
        parts.append(Shape.oval(4, 5, Theme.trunk, hub.x - 1, hub.y + 0.5))
        return parts
    }

    private static func millRoof() -> [SKNode] {
        func point(_ x: Double, _ y: Double, _ z: CGFloat) -> CGPoint { IsoProjection.point(Vec2(-0.25 + x, y), height: z) }
        let gable = [point(0.76, 0.8, 43), point(0.76, 0, 80), point(0.76, -0.8, 43)]
        var parts: [SKNode] = [
            Shape.polygon(gable, fill: Theme.machineAccent.shaded(0.7)),
            Shape.line(gable, color: Theme.trunk, width: 3),
            Shape.polygon([point(-0.78, 0.84, 41), point(0.78, 0.84, 41), point(0.78, 0, 81), point(-0.78, 0, 81)], fill: Theme.machine)
        ]
        var shingles: [(CGPoint, CGPoint)] = []
        for row in 1..<6 {
            let t = Double(row) / 6, y = 0.84 * (1 - t), z = CGFloat(41 + 40 * t)
            parts.append(Shape.line([point(-0.78, y, z), point(0.78, y, z)], color: Theme.machine.shaded(0.72), width: 1.2))
            for x in stride(from: -0.7 + Double(row % 2) * 0.12, to: 0.78, by: 0.25) {
                shingles.append((point(x, y, z), point(x, y + 0.14, z - 6.6)))
            }
        }
        parts.append(Shape.lines(shingles, color: Theme.machine.shaded(0.76), width: 1))
        parts.append(Shape.line([point(-0.78, 0, 81), point(0.78, 0, 81)], color: Theme.machine.shaded(1.25), width: 3))
        return parts
    }

    static func bush(_ size: CGFloat) -> SKNode {
        var parts: [SKNode] = [
            Shape.soft(width: 78, height: 38),
            Shape.poly([(-4, 0), (5, 0), (3, 20), (-2, 20)], Theme.trunk)
        ]
        let clumps: [(x: CGFloat, y: CGFloat, width: CGFloat, light: CGFloat)] = [
            (-14, 27, 32, 0.68), (15, 28, 32, 0.6), (0, 32, 46, 0.8), (-10, 41, 32, 0.98), (9, 43, 28, 0.86), (-5, 48, 24, 1.14)
        ]
        for clump in clumps { parts.append(Shape.oval(clump.width, clump.width * 0.8, Theme.leaf.shaded(clump.light), clump.x, clump.y)) }
        for index in 0..<16 {
            let angle = CGFloat(index) * 2.4, distance = 5 + CGFloat(index) * 1.25
            let color = Theme.leaf.shaded(index % 3 == 0 ? 0.62 : 1.32)
            parts.append(Shape.oval(6, 3.4, color, cos(angle) * distance - 3, 36 + sin(angle) * distance * 0.7))
        }
        let bush = Shape.group(parts)
        bush.setScale(size)
        return Shape.group([bush])
    }

    static func fencePost() -> SKNode {
        Shape.group([
            Shape.box(size: Vec2(0.2, 0.2), height: 17, color: Theme.fence),
            Shape.box(size: Vec2(0.26, 0.26), height: 2.5, base: 15, color: Theme.fence.shaded(1.12))
        ])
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
        var parts: [SKNode] = [Shape.soft(width: 66, height: 32), Shape.bar(-4, 0, 8, 18, 2, Theme.trunk)]
        let layers: [(y: CGFloat, half: CGFloat, height: CGFloat)] = [(10, 26, 26), (23, 22, 25), (37, 17, 23), (51, 11, 20)]
        for layer in layers {
            let y = layer.y, half = layer.half, tip = layer.y + layer.height
            // Ragged lower edge, the lit left half on top.
            let left: [(CGFloat, CGFloat)] = [(-half, y), (-half * 0.55, y + 1), (-half * 0.3, y - 4), (0, y - 5)]
            let right: [(CGFloat, CGFloat)] = [(half * 0.35, y - 4), (half * 0.6, y + 1), (half, y), (0, tip)]
            parts.append(Shape.poly(left + right, Theme.leaf.shaded(0.66)))
            parts.append(Shape.poly(left + [(0, tip)], Theme.leaf.shaded(0.92)))
            parts.append(Shape.stroke([(-half * 0.6, y + 4), (-2, tip - 4)], Theme.leaf.shaded(1.2), 1.2))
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
        var left: [(CGPoint, CGPoint)] = [], right: [(CGPoint, CGPoint)] = []
        for z in stride(from: CGFloat(16), to: 84, by: 9) {
            let half = 26 - (z - 14) * 0.115
            left.append((CGPoint(x: -half, y: z), CGPoint(x: 0, y: z - 11)))
            right.append((CGPoint(x: 0, y: z - 11), CGPoint(x: half, y: z)))
        }
        return Shape.group([
            Shape.soft(width: 120, height: 62),
            Shape.box(size: Vec2(1.1, 1.1), height: 12, color: Theme.rock),
            Shape.poly([(-26, 14), (0, 2), (0, 88), (-17, 92)], Theme.machineAccent),
            Shape.poly([(0, 2), (26, 14), (17, 92), (0, 88)], Theme.machineAccent.shaded(0.8)),
            Shape.poly([(-23, 90), (0, 81), (0, 118)], Theme.bundleBand),
            Shape.poly([(0, 81), (23, 90), (0, 118)], Theme.bundleBand.shaded(0.75)),
            Shape.lines(left, color: UIColor.black.withAlphaComponent(0.14), width: 1),
            Shape.lines(right, color: UIColor.black.withAlphaComponent(0.18), width: 1),
            Shape.bar(-15, 44, 9, 14, 4, Theme.windowDark),
            Shape.bar(6, 6, 11, 21, 4, Theme.door)
        ])
    }

    /// The windmill's four sails, centered on the hub.
    static func sails() -> SKNode {
        var parts: [SKNode] = []
        for turn in 0..<4 {
            var ribs: [(CGPoint, CGPoint)] = [(CGPoint(x: 13, y: 14), CGPoint(x: 13, y: 51))]
            for y in stride(from: CGFloat(20), to: 50, by: 7) { ribs.append((CGPoint(x: 0, y: y), CGPoint(x: 13, y: y))) }
            let blade = Shape.group([
                Shape.stroke([(0, 0), (0, 52)], Theme.wood, 3),
                Shape.bar(1, 14, 12, 37, 1, Theme.machineAccent),
                Shape.lines(ribs, color: Theme.wood, width: 1.2)
            ])
            blade.zRotation = CGFloat(turn) * .pi / 2
            parts.append(blade)
        }
        parts.append(Shape.oval(11, 11, Theme.wood))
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
        var parts = [
            Shape.box(size: Vec2(0.56, 0.56), height: height, color: Theme.stone),
            Shape.stoneRows(halfWidth: 0.28, halfDepth: 0.28, base: 0, height: height)
        ]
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
