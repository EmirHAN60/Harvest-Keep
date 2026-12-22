import SpriteKit

/// The archer towers of the village. They change together with the soldiers, every ten waves:
/// 1 timber platform, 2 stone tower with a roof, 3 guarded keep, 4 frost spire, 5 dark fort.
/// Drawn in two halves, so the archer stands between them.
@MainActor
enum TowerArt {
    private struct Plan {
        let height: CGFloat
        let half: Double
        let stone: UIColor
        let roof: UIColor
        let cloth: UIColor
    }

    private static func plan(_ tier: SkinTier) -> Plan {
        switch tier.art {
        case 0: return Plan(height: 56, half: 0.42, stone: Theme.wood, roof: Theme.wood, cloth: Theme.bundleBand)
        case 1: return Plan(height: 62, half: 0.42, stone: UIColor(hex: 0xA3A5A4), roof: Theme.roof, cloth: Theme.roof)
        case 2: return Plan(height: 68, half: 0.45, stone: UIColor(hex: 0xB9B1A0), roof: UIColor(hex: 0x8E3A33), cloth: UIColor(hex: 0x97313A))
        case 3: return Plan(height: 73, half: 0.45, stone: UIColor(hex: 0x93A9B5), roof: UIColor(hex: 0x3C6E92), cloth: UIColor(hex: 0x3C6E92))
        default: return Plan(height: 78, half: 0.48, stone: UIColor(hex: 0x565064), roof: UIColor(hex: 0x2C2440), cloth: UIColor(hex: 0x34284C))
        }
    }

    /// How high above the ground the archer stands.
    static func platformHeight(tier: SkinTier) -> CGFloat { plan(tier).height }

    static func basePicture(tier: SkinTier) -> Picture { Picture(key: "tower.base.\(tier.key)", finish: .building) { base(tier: tier) } }
    static func frontPicture(tier: SkinTier) -> Picture { Picture(key: "tower.front.\(tier.key)", finish: .building) { front(tier: tier) } }

    // MARK: Back half

    /// Everything the archer stands in front of.
    static func base(tier: SkinTier) -> SKNode {
        let plan = plan(tier), half = plan.half, isTimber = tier.art == 0
        let deck = isTimber ? Theme.wood : plan.stone.shaded(1.06)
        var parts: [SKNode] = [Shape.soft(width: 96, height: 54)]
        parts += isTimber ? scaffold(plan) : stoneShaft(plan, tier: tier)
        parts.append(Shape.box(size: Vec2(half * 2 + 0.24, half * 2 + 0.24), height: 5, base: plan.height, color: deck))
        parts += parapet(tier: tier, half: half + 0.08, base: plan.height + 5, color: deck, isFront: false)
        return Shape.group(parts)
    }

    /// A point on one of the two visible walls. `along` runs along the wall in tiles.
    private static func point(_ isLeft: Bool, _ along: Double, _ z: CGFloat, half: Double) -> CGPoint {
        IsoProjection.point(isLeft ? Vec2(along, half) : Vec2(half, along), height: z)
    }

    private static func scaffold(_ plan: Plan) -> [SKNode] {
        let half = plan.half, height = plan.height
        func post(_ x: Double, _ y: Double, _ light: CGFloat, _ width: CGFloat) -> SKNode {
            Shape.line([IsoProjection.point(Vec2(x, y), height: 4), IsoProjection.point(Vec2(x * 0.9, y * 0.9), height: height)],
                       color: Theme.wood.shaded(light), width: width)
        }
        var parts: [SKNode] = [
            Shape.box(size: Vec2(0.98, 0.98), height: 6, color: Theme.rock),
            Shape.stoneRows(halfWidth: 0.49, halfDepth: 0.49, base: 0, height: 6, step: 6),
            post(-half, -half, 0.8, 5), post(half, -half, 0.8, 5), post(-half, half, 0.8, 5)
        ]
        for isLeft in [true, false] {
            func beam(_ from: (Double, CGFloat), _ to: (Double, CGFloat), _ light: CGFloat) {
                parts.append(Shape.line([point(isLeft, from.0, from.1, half: half), point(isLeft, to.0, to.1, half: half)],
                                        color: Theme.wood.shaded(light), width: 3))
            }
            beam((-half, 10), (half, height - 12), 0.75)
            beam((half, 10), (-half, height - 12), 1)
            beam((-half, 30), (half, 30), 1)
        }
        parts.append(post(half, half, 1.15, 5.5))
        return parts
    }

    private static func stoneShaft(_ plan: Plan, tier: SkinTier) -> [SKNode] {
        let half = plan.half, height = plan.height, stone = plan.stone
        var parts: [SKNode] = [
            Shape.box(size: Vec2(half * 2 + 0.26, half * 2 + 0.26), height: 9, color: stone.shaded(0.82)),
            Shape.stoneRows(halfWidth: half + 0.13, halfDepth: half + 0.13, base: 0, height: 9, step: 9),
            Shape.box(size: Vec2(half * 2, half * 2), height: height - 9, base: 9, color: stone),
            Shape.stoneRows(halfWidth: half, halfDepth: half, base: 9, height: height - 9, step: 9)
        ]
        for along in [-half, half] {
            parts.append(Shape.line([point(true, along, 9, half: half), point(true, along, height, half: half)], color: stone.shaded(0.75), width: 2))
        }
        for isLeft in [true, false] {
            let slit = point(isLeft, 0, height * 0.56, half: half), isLit = tier.art >= 2
            if isLit { parts.append(Shape.soft(width: 18, height: 26, color: Theme.windowLit, alpha: 0.5, at: slit)) }
            parts.append(Shape.bar(slit.x - 2, slit.y - 7, 4, 14, 1.5, isLit ? Theme.windowLit : Theme.windowDark))
        }
        if tier.art >= 2 { parts += [true, false].map { banner(isLeft: $0, plan: plan, trim: tier.trim) } }
        if tier.art >= 3 {
            // Spikes on the foot of the tower.
            for isLeft in [true, false] {
                for along in [-half, half] {
                    let foot = point(isLeft, along, 14, half: half + 0.13)
                    parts.append(Shape.poly([(foot.x - 4, foot.y - 6), (foot.x, foot.y + 13), (foot.x + 4, foot.y - 6)], tier.trim))
                }
            }
        }
        return parts
    }

    /// A hanging cloth right under the platform.
    private static func banner(isLeft: Bool, plan: Plan, trim: UIColor) -> SKNode {
        let top = plan.height - 5
        func spot(_ along: Double, _ z: CGFloat) -> CGPoint { point(isLeft, along, z, half: plan.half + 0.02) }
        return Shape.group([
            Shape.polygon([spot(-0.15, top), spot(0.15, top), spot(0.15, top - 22), spot(0, top - 17), spot(-0.15, top - 22)], fill: plan.cloth),
            Shape.line([spot(-0.18, top), spot(0.18, top)], color: trim, width: 2)
        ])
    }

    /// The low wall along the two back edges or the two front edges of the platform.
    private static func parapet(tier: SkinTier, half: Double, base: CGFloat, color: UIColor, isFront: Bool) -> [SKNode] {
        let edge = isFront ? half : -half, isTimber = tier.art == 0
        var parts: [SKNode] = []
        if !isTimber {
            parts.append(Shape.box(center: Vec2(0, edge), size: Vec2(half * 2 + 0.1, 0.12), height: 5, base: base, color: color))
            parts.append(Shape.box(center: Vec2(edge, 0), size: Vec2(0.12, half * 2 + 0.1), height: 5, base: base, color: color))
        }
        let size = isTimber ? Vec2(0.08, 0.08) : Vec2(0.17, 0.17), height: CGFloat = isTimber ? 11 : 7, lift: CGFloat = isTimber ? 0 : 5
        for along in [-half, 0, half] {
            parts.append(Shape.box(center: Vec2(along, edge), size: size, height: height, base: base + lift, color: color))
            if along != edge { parts.append(Shape.box(center: Vec2(edge, along), size: size, height: height, base: base + lift, color: color)) }
        }
        func rails(_ offset: Double, _ z: CGFloat, _ color: UIColor, _ width: CGFloat) {
            for (from, to) in [(Vec2(-half, offset), Vec2(half, offset)), (Vec2(offset, -half), Vec2(offset, half))] {
                parts.append(Shape.line([IsoProjection.point(from, height: z), IsoProjection.point(to, height: z)], color: color, width: width))
            }
        }
        if isTimber { rails(edge, base + 9, color.shaded(1.15), 3) }
        if tier.art >= 2, isFront { rails(half + 0.06, base + 1, tier.trim, 2) }
        return parts
    }

    // MARK: Front half

    /// Drawn over the archer: the front parapet, corner posts and the roof or the flag.
    static func front(tier: SkinTier) -> SKNode {
        let plan = plan(tier), half = plan.half + 0.08, deck = plan.height + 5
        let color = tier.art == 0 ? Theme.wood : plan.stone.shaded(1.06)
        var parts = parapet(tier: tier, half: half, base: deck, color: color, isFront: true)
        if tier.art == 0 {
            let foot = IsoProjection.point(Vec2(-half, -half), height: deck)
            parts.append(Shape.stroke([(foot.x, foot.y), (foot.x, foot.y + 62)], Theme.wood, 2.5))
            parts.append(Shape.poly([(foot.x + 1, foot.y + 62), (foot.x + 20, foot.y + 56), (foot.x + 1, foot.y + 49)], plan.cloth))
            return Shape.group(parts)
        }
        for corner in [Vec2(-half, half), Vec2(half, -half), Vec2(half, half)] {
            parts.append(Shape.line([IsoProjection.point(corner, height: deck), IsoProjection.point(corner, height: deck + 38)], color: Theme.trunk, width: 3))
        }
        let base = plan.height + 42, eaves = half + 0.12, rise = 22 + CGFloat(tier.art) * 5, tip = base + rise
        parts.append(CastleArt.roof(center: .zero, half: eaves, base: base, height: rise, color: plan.roof))
        parts.append(Shape.line([Vec2(-eaves, eaves), Vec2(eaves, eaves), Vec2(eaves, -eaves)].map { IsoProjection.point($0, height: base) },
                                color: tier.art >= 2 ? tier.trim : Theme.trunk, width: 2.6))
        if tier.art >= 3 {
            parts.append(Shape.soft(width: 46, height: 46, color: tier.trim, alpha: 0.7, at: CGPoint(x: 0, y: tip + 5)))
            parts.append(Shape.poly([(0, tip - 3), (5, tip + 6), (0, tip + 18), (-5, tip + 6)], tier.trim))
        } else {
            parts.append(Shape.oval(7, 7, tier.art == 2 ? Theme.coin : Theme.steel, 0, tip))
        }
        return Shape.group(parts)
    }
}
