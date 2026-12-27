import SpriteKit

/// The castle at each upgrade level. Every level adds something you can see from across the map:
/// 1 timber fort, 2 stone walls and towers, 3 battlements and gate, 4 pointed tower roofs and lit windows,
/// 5 marble with a second storey and gold trim, 6 golden roofs and a crystal spire.
@MainActor
enum CastleArt {
    private struct Plan {
        let wall: CGFloat
        let tower: CGFloat
        let keep: CGFloat
        let scale: CGFloat
    }

    private static let plans = [
        Plan(wall: 24, tower: 36, keep: 52, scale: 0.9),
        Plan(wall: 32, tower: 44, keep: 66, scale: 0.98),
        Plan(wall: 38, tower: 54, keep: 78, scale: 1.05),
        Plan(wall: 42, tower: 60, keep: 86, scale: 1.12),
        Plan(wall: 46, tower: 66, keep: 90, scale: 1.18),
        Plan(wall: 50, tower: 72, keep: 96, scale: 1.24)
    ]

    /// Height of the highest roof, so effects can start there.
    static func height(level: Int) -> CGFloat {
        let plan = plan(level)
        return (plan.keep + (level >= 5 ? 74 : 34)) * plan.scale
    }

    /// `isFrosted` is the skin from the shop: icy walls, blue roofs and snow. It only changes the look.
    static func draw(level: Int, isFrosted: Bool = false) -> SKNode {
        let plan = plan(level)
        let stone = pick(isFrosted ? Theme.frostWalls : Theme.castleWalls, level)
        let roofColor = pick(isFrosted ? Theme.frostRoofs : Theme.castleRoofs, level)

        func corner(_ x: Double, _ y: Double) -> SKNode {
            tower(at: Vec2(x, y), height: plan.tower, level: level, stone: stone, roofColor: roofColor, isFrosted: isFrosted)
        }

        var parts: [SKNode] = [Shape.soft(width: 270, height: 152, alpha: 0.42)]
        if level >= 3 { parts.append(Shape.box(size: Vec2(2.75, 2.75), height: 5, color: stone.shaded(0.8))) }
        parts.append(corner(-1, -1))
        parts.append(Shape.box(size: Vec2(2.1, 2.1), height: plan.wall, color: stone))
        if level == 1 {
            parts.append(planks(height: plan.wall))
        } else {
            parts.append(bricks(half: 1.05, base: 0, height: plan.wall))
            parts.append(Shape.stoneRows(halfWidth: 1.05, halfDepth: 1.05, base: 0, height: plan.wall, step: 9))
        }
        if level >= 5 { parts.append(trim(half: 1.05, z: plan.wall - 6)) }
        if level >= 3 { parts.append(merlons(half: 1.0, base: plan.wall, color: stone, front: false)) }
        parts.append(keep(level: level, plan: plan, stone: stone, roofColor: roofColor, isFrosted: isFrosted))
        if level >= 3 { parts.append(merlons(half: 1.0, base: plan.wall, color: stone, front: true)) }
        parts.append(gate(level: level))
        parts.append(corner(-1, 1))
        parts.append(corner(1, -1))
        parts.append(corner(1, 1))
        if level >= 4 {
            parts.append(banner(on: .left, color: pick(Theme.flags, level), top: plan.wall - 4))
            parts.append(banner(on: .right, color: pick(Theme.flags, level), top: plan.wall - 4))
        }
        let castle = Shape.group(parts)
        castle.setScale(plan.scale)
        return Shape.group([castle])
    }

    private static func plan(_ level: Int) -> Plan { pick(plans, level) }

    /// Levels start at 1. Anything above the last entry keeps the best look.
    private static func pick<T>(_ list: [T], _ level: Int) -> T { list[min(max(level, 1), list.count) - 1] }

    // MARK: Parts

    private static func keep(level: Int, plan: Plan, stone: UIColor, roofColor: UIColor, isFrosted: Bool) -> SKNode {
        let half = 0.56
        var parts: [SKNode] = [
            Shape.box(size: Vec2(half * 2, half * 2), height: plan.keep - plan.wall, base: plan.wall, color: stone.shaded(1.05)),
            Shape.stoneRows(halfWidth: half, halfDepth: half, base: plan.wall, height: plan.keep - plan.wall, step: 9),
            windows(half: half, z: plan.wall + (plan.keep - plan.wall) * 0.42, isLit: level >= 4)
        ]
        var top = plan.keep
        if level >= 5 {
            parts.append(trim(half: half, z: top - 4))
            parts.append(merlons(half: half - 0.04, base: top, color: stone, front: false))
            parts.append(Shape.box(size: Vec2(0.76, 0.76), height: 36, base: top, color: stone.shaded(1.08)))
            parts.append(windows(half: 0.38, z: top + 14, isLit: true))
            parts.append(merlons(half: half - 0.04, base: top, color: stone, front: true))
            top += 36
        }
        let roofHalf = level >= 5 ? 0.5 : 0.72
        let roofHeight: CGFloat = level >= 5 ? 38 : 24 + CGFloat(level) * 3
        parts.append(roof(center: .zero, half: roofHalf, base: top, height: roofHeight, color: roofColor))
        if isFrosted { parts.append(snowCap(center: .zero, half: roofHalf, base: top, height: roofHeight)) }
        let tip = top + roofHeight
        if level >= 6 {
            parts.append(Shape.soft(width: 96, height: 96, color: Theme.gemLight, alpha: 0.7, at: CGPoint(x: 0, y: tip + 12)))
            parts.append(Shape.polygon([
                CGPoint(x: 0, y: tip - 6), CGPoint(x: 9, y: tip + 10), CGPoint(x: 0, y: tip + 34), CGPoint(x: -9, y: tip + 10)
            ], fill: Theme.gem, stroke: .white, lineWidth: 1.5))
        } else {
            parts.append(flag(at: CGPoint(x: 0, y: tip - 2), color: pick(Theme.flags, level)))
        }
        return Shape.group(parts)
    }

    private static func tower(at center: Vec2, height: CGFloat, level: Int, stone: UIColor, roofColor: UIColor, isFrosted: Bool) -> SKNode {
        let foot = IsoProjection.point(center)
        if level == 1 {
            // Sharpened logs instead of towers.
            let logs = [Vec2(-0.12, -0.12), Vec2(-0.12, 0.14), Vec2(0.14, -0.12), Vec2(0.14, 0.14)].map { offset -> SKNode in
                let base = IsoProjection.point(center + offset)
                return Shape.polygon([
                    CGPoint(x: base.x - 6, y: base.y), CGPoint(x: base.x + 6, y: base.y), CGPoint(x: base.x + 6, y: base.y + height - 8),
                    CGPoint(x: base.x, y: base.y + height + 4), CGPoint(x: base.x - 6, y: base.y + height - 8)
                ], fill: Theme.trunk.shaded(1.15), stroke: Theme.trunk.shaded(0.7), lineWidth: 1)
            }
            return Shape.group(logs)
        }
        let width = level >= 4 ? 0.7 : 0.62
        var parts: [SKNode] = [
            Shape.box(center: center, size: Vec2(width, width), height: height, color: stone.shaded(0.97)),
            Shape.stoneRows(center: center, halfWidth: width / 2, halfDepth: width / 2, base: 0, height: height, step: 9),
            Shape.box(center: center, size: Vec2(width + 0.16, width + 0.16), height: 8, base: height, color: isFrosted ? Theme.snow : stone.shaded(1.08))
        ]
        if isFrosted { parts.append(icicles(center: center, half: (width + 0.16) / 2, base: height)) }
        if level >= 5 {
            parts.append(Shape.box(center: center, size: Vec2(width + 0.18, width + 0.18), height: 2.5, base: height, color: Theme.coin))
        }
        let slit = level >= 4 ? Theme.windowLit : Theme.windowDark
        for side: CGFloat in [-1, 1] {
            let x = foot.x + side * CGFloat(width) * 16
            parts.append(Shape.roundedRect(CGRect(x: x - 2, y: foot.y + height * 0.58, width: 4, height: 11), radius: 2, fill: slit))
        }
        if level == 3 {
            for offset in [Vec2(-0.27, -0.27), Vec2(-0.27, 0.27), Vec2(0.27, -0.27), Vec2(0.27, 0.27)] {
                parts.append(Shape.box(center: center + offset, size: Vec2(0.2, 0.2), height: 8, base: height + 8, color: stone.shaded(1.08)))
            }
        } else if level >= 4 {
            let roofHeight: CGFloat = level >= 6 ? 40 : 31
            parts.append(roof(center: center, half: 0.44, base: height + 8, height: roofHeight, color: roofColor))
            if isFrosted { parts.append(snowCap(center: center, half: 0.44, base: height + 8, height: roofHeight)) }
            if level >= 5 {
                parts.append(Shape.ellipse(width: 7, height: 7, fill: Theme.coin, at: CGPoint(x: foot.x, y: foot.y + height + 8 + roofHeight)))
            }
        }
        return Shape.group(parts)
    }

    /// A pointed roof with rows of tiles.
    static func roof(center: Vec2, half: Double, base: CGFloat, height: CGFloat, color: UIColor) -> SKNode {
        let left = IsoProjection.point(center + Vec2(-half, half), height: base)
        let front = IsoProjection.point(center + Vec2(half, half), height: base)
        let right = IsoProjection.point(center + Vec2(half, -half), height: base)
        let peak = IsoProjection.point(center, height: base + height)
        func between(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
        var parts: [SKNode] = [
            Shape.polygon([left, front, peak], fill: color),
            Shape.polygon([front, right, peak], fill: color.shaded(0.74))
        ]
        for t: CGFloat in [0.14, 0.28, 0.42, 0.56, 0.7] {
            let edge = between(front, peak, t)
            parts.append(Shape.line([between(left, peak, t), edge], color: color.shaded(0.8), width: 1.5))
            parts.append(Shape.line([edge, between(right, peak, t)], color: color.shaded(0.6), width: 1.5))
        }
        parts.append(Shape.line([front, peak], color: color.shaded(1.25), width: 1.5))
        return Shape.group(parts)
    }

    /// Ice hanging from the two visible edges of a square ledge.
    private static func icicles(center: Vec2, half: Double, base: CGFloat) -> SKNode {
        let left = IsoProjection.point(center + Vec2(-half, half), height: base)
        let front = IsoProjection.point(center + Vec2(half, half), height: base)
        let right = IsoProjection.point(center + Vec2(half, -half), height: base)
        var parts: [SKNode] = []
        for (from, to) in [(left, front), (front, right)] {
            for (index, length) in [CGFloat(7), 12, 8, 10].enumerated() {
                let t = (CGFloat(index) + 0.5) / 4
                let x = from.x + (to.x - from.x) * t, y = from.y + (to.y - from.y) * t + 1
                parts.append(Shape.polygon([CGPoint(x: x - 2, y: y), CGPoint(x: x + 2, y: y), CGPoint(x: x, y: y - length)], fill: Theme.snow))
            }
        }
        return Shape.group(parts)
    }

    /// Snow on the upper part of a roof with the same measures.
    private static func snowCap(center: Vec2, half: Double, base: CGFloat, height: CGFloat) -> SKNode {
        let share = 0.66
        return roof(center: center, half: half * share, base: base + height * CGFloat(1 - share), height: height * CGFloat(share) + 1, color: Theme.snow)
    }

    private static func flag(at foot: CGPoint, color: UIColor) -> SKNode {
        Shape.group([
            Shape.line([foot, CGPoint(x: foot.x, y: foot.y + 25)], color: Theme.wood, width: 2.5),
            Shape.polygon([
                CGPoint(x: foot.x + 1, y: foot.y + 25), CGPoint(x: foot.x + 23, y: foot.y + 18), CGPoint(x: foot.x + 1, y: foot.y + 11)
            ], fill: color)
        ])
    }

    // MARK: Wall details

    private enum Face { case left, right }

    /// A point on one of the two visible walls. `u` runs along the wall, `z` upwards.
    private static func onFace(_ face: Face, half: Double, _ u: Double, _ z: CGFloat) -> CGPoint {
        IsoProjection.point(face == .left ? Vec2(u, half) : Vec2(half, u), height: z)
    }

    private static func patch(_ face: Face, half: Double, from u0: Double, to u1: Double, _ z0: CGFloat, _ z1: CGFloat, color: UIColor) -> SKNode {
        Shape.polygon([onFace(face, half: half, u0, z0), onFace(face, half: half, u1, z0),
                       onFace(face, half: half, u1, z1), onFace(face, half: half, u0, z1)], fill: color)
    }

    private static func bricks(half: Double, base: CGFloat, height: CGFloat) -> SKNode {
        var parts: [SKNode] = []
        var row = 0
        for z in stride(from: base + 4, to: base + height - 8, by: 9) {
            for face in [Face.left, .right] {
                for column in 0..<4 where (row * 3 + column * 5) % 4 != 0 {
                    let u = -0.8 + Double(column) * 0.42 + (row % 2 == 0 ? 0 : 0.2)
                    let color = UIColor(hex: (row + column) % 2 == 0 ? 0x000000 : 0xFFFFFF, alpha: 0.12)
                    parts.append(patch(face, half: half, from: u, to: u + 0.26, z, z + 5, color: color))
                }
            }
            row += 1
        }
        return Shape.group(parts)
    }

    private static func planks(height: CGFloat) -> SKNode {
        var parts: [SKNode] = []
        for face in [Face.left, .right] {
            for u in stride(from: -0.9, through: 0.9, by: 0.2) {
                parts.append(Shape.line([onFace(face, half: 1.05, u, 1), onFace(face, half: 1.05, u, height)],
                                        color: Theme.trunk.withAlphaComponent(0.55), width: 1.5))
            }
            parts.append(patch(face, half: 1.05, from: -1.05, to: 1.05, height * 0.62, height * 0.62 + 4, color: Theme.trunk))
        }
        return Shape.group(parts)
    }

    private static func trim(half: Double, z: CGFloat) -> SKNode {
        Shape.group([
            patch(.left, half: half, from: -half, to: half, z, z + 3, color: Theme.coin),
            patch(.right, half: half, from: -half, to: half, z, z + 3, color: Theme.coinDark)
        ])
    }

    /// Battlements along the two back edges or the two front edges of a square roof.
    private static func merlons(half: Double, base: CGFloat, color: UIColor, front: Bool) -> SKNode {
        let edge = front ? half : -half
        let count = half > 0.8 ? 6 : 4
        var parts: [SKNode] = []
        for index in 0..<count {
            let u = -half + 2 * half * Double(index) / Double(count - 1)
            let size = Vec2(0.17, 0.17)
            parts.append(Shape.box(center: Vec2(u, edge), size: size, height: 8, base: base, color: color.shaded(1.06)))
            if u != edge {
                parts.append(Shape.box(center: Vec2(edge, u), size: size, height: 8, base: base, color: color.shaded(1.06)))
            }
        }
        return Shape.group(parts)
    }

    private static func windows(half: Double, z: CGFloat, isLit: Bool) -> SKNode {
        let color = isLit ? Theme.windowLit : Theme.windowDark
        var parts: [SKNode] = []
        for face in [Face.left, .right] {
            for u in [-half * 0.45, half * 0.45] {
                let center = onFace(face, half: half, u, z)
                if isLit { parts.append(Shape.soft(width: 22, height: 26, color: Theme.windowLit, alpha: 0.45, at: center)) }
                parts.append(Shape.roundedRect(CGRect(x: center.x - 3, y: center.y - 5, width: 6, height: 11), radius: 3, fill: color))
            }
        }
        return Shape.group(parts)
    }

    /// The gate is on the right wall, towards the lane.
    private static func gate(level: Int) -> SKNode {
        let z: CGFloat = level == 1 ? 17 : 24
        func door(_ inset: Double, _ top: CGFloat, _ color: UIColor) -> SKNode {
            let u = 0.3 - inset
            return Shape.polygon([
                onFace(.right, half: 1.05, -u, 0), onFace(.right, half: 1.05, u, 0), onFace(.right, half: 1.05, u, top - 6),
                onFace(.right, half: 1.05, u * 0.5, top), onFace(.right, half: 1.05, -u * 0.5, top), onFace(.right, half: 1.05, -u, top - 6)
            ], fill: color)
        }
        var parts: [SKNode] = [
            door(0, z, level >= 5 ? Theme.coin : Theme.trunk.shaded(0.75)),
            door(0.06, z - 3, Theme.door)
        ]
        if level >= 3 {
            for u in [-0.12, 0, 0.12] {
                parts.append(Shape.line([onFace(.right, half: 1.05, u, 1), onFace(.right, half: 1.05, u, z - 6)], color: Theme.steel.shaded(0.7), width: 1.5))
            }
            parts.append(Shape.line([onFace(.right, half: 1.05, -0.22, z * 0.45), onFace(.right, half: 1.05, 0.22, z * 0.45)], color: Theme.steel.shaded(0.7), width: 1.5))
        }
        return Shape.group(parts)
    }

    private static func banner(on face: Face, color: UIColor, top: CGFloat) -> SKNode {
        let center = face == .left ? 0.0 : 0.52
        func point(_ u: Double, _ z: CGFloat) -> CGPoint { onFace(face, half: 1.06, center + u, z) }
        return Shape.group([
            Shape.polygon([point(-0.13, top), point(0.13, top), point(0.13, top - 26), point(0, top - 20), point(-0.13, top - 26)], fill: color),
            Shape.line([point(-0.16, top), point(0.16, top)], color: Theme.coin, width: 2.5)
        ])
    }
}
