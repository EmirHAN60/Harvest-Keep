import SpriteKit

/// The archer towers of the village. They change together with the soldiers, every ten waves:
/// 1 timber, 2 stone, 3 battlements with a gold band, 4 pale ice stone, 5 dark stone with golden tips.
@MainActor
enum TowerArt {
    static func draw(tier: SkinTier) -> SKNode {
        let art = tier.art
        let stone = [Theme.trunk.shaded(1.3), Theme.stone.shaded(0.86), Theme.stone, UIColor(hex: 0xD6E8F2), UIColor(hex: 0x6B6780)][art]
        let height = 58 + CGFloat(art) * 5
        let deck = height + 7

        var parts: [SKNode] = [
            Shape.soft(width: 96, height: 54, alpha: 0.45),
            Shape.box(size: Vec2(1.0, 1.0), height: 7, color: Theme.rock.shaded(0.85)),
            Shape.box(size: Vec2(0.76, 0.76), height: height - 7, base: 7, color: stone)
        ]
        parts += art == 0 ? braces(height: height) : courses(height: height)
        // The door and a slit on the two visible faces.
        parts.append(face(.left, from: -0.13, to: 0.13, bottom: 7, top: 25, fill: Theme.door))
        parts.append(face(.right, from: -0.05, to: 0.05, bottom: height * 0.55, top: height * 0.55 + 13, fill: art >= 2 ? Theme.windowLit : Theme.windowDark))
        parts.append(Shape.box(size: Vec2(1.04, 1.04), height: 7, base: height, color: stone.shaded(1.08)))
        if art >= 2 { parts.append(Shape.box(size: Vec2(1.06, 1.06), height: 2.5, base: height, color: tier.trim)) }

        parts.append(contentsOf: battlements([Vec2(-0.43, -0.43), Vec2(0, -0.43), Vec2(-0.43, 0), Vec2(0.43, -0.43), Vec2(-0.43, 0.43)], base: deck, color: stone))
        parts.append(archer(tier: tier, feet: deck))
        parts.append(contentsOf: battlements([Vec2(0.43, 0), Vec2(0, 0.43), Vec2(0.43, 0.43)], base: deck, color: stone))
        parts.append(banner(tier: tier, top: height - 4))
        return Shape.group(parts)
    }

    // MARK: Parts

    private enum Side { case left, right }

    /// A flat patch on one of the two walls facing the camera. `from` and `to` are tiles along the wall.
    private static func face(_ side: Side, from: Double, to: Double, bottom: CGFloat, top: CGFloat, fill: UIColor) -> SKNode {
        let half = 0.385
        func point(_ along: Double, _ z: CGFloat) -> CGPoint {
            IsoProjection.point(side == .left ? Vec2(along, half) : Vec2(half, -along), height: z)
        }
        return Shape.polygon([point(from, bottom), point(to, bottom), point(to, top), point(from, top)], fill: fill)
    }

    /// Crossed beams on the timber tower.
    private static func braces(height: CGFloat) -> [SKNode] {
        let color = Theme.trunk.shaded(0.72)
        var lines: [SKNode] = []
        for side in [-1.0, 1.0] {
            func point(_ along: Double, _ z: CGFloat) -> CGPoint {
                IsoProjection.point(side < 0 ? Vec2(along, 0.385) : Vec2(0.385, along), height: z)
            }
            lines.append(Shape.line([point(-0.36, 30), point(0.36, height - 4)], color: color, width: 2.6))
            lines.append(Shape.line([point(0.36, 30), point(-0.36, height - 4)], color: color, width: 2.6))
            lines.append(Shape.line([point(-0.36, 29), point(0.36, 29)], color: color, width: 2.6))
        }
        return lines
    }

    /// Thin joints that make the walls read as stone blocks.
    private static func courses(height: CGFloat) -> [SKNode] {
        var lines: [SKNode] = []
        let color = UIColor.black.withAlphaComponent(0.16)
        for (row, z) in stride(from: CGFloat(17), to: height - 2, by: 10).enumerated() {
            lines.append(Shape.line([IsoProjection.point(Vec2(-0.38, 0.38), height: z), IsoProjection.point(Vec2(0.38, 0.38), height: z),
                                     IsoProjection.point(Vec2(0.38, -0.38), height: z)], color: color, width: 1))
            let shift = row % 2 == 0 ? 0.12 : -0.14
            for spot in [Vec2(shift, 0.38), Vec2(0.38, shift)] {
                lines.append(Shape.line([IsoProjection.point(spot, height: z), IsoProjection.point(spot, height: z + 10)], color: color, width: 1))
            }
        }
        return lines
    }

    private static func battlements(_ spots: [Vec2], base: CGFloat, color: UIColor) -> [SKNode] {
        spots.map { Shape.box(center: $0, size: Vec2(0.2, 0.2), height: 9, base: base, color: color.shaded(1.1)) }
    }

    /// The archer on duty, seen from the waist up behind the battlements.
    private static func archer(tier: SkinTier, feet: CGFloat) -> SKNode {
        let cloth = tier.cloth(UIColor(hex: 0x3F9B5A))
        let bow = CGMutablePath()
        bow.addArc(center: CGPoint(x: 9, y: feet + 14), radius: 11, startAngle: -1.2, endAngle: 1.2, clockwise: false)
        let wood = SKShapeNode(path: bow)
        wood.strokeColor = tier.weaponGlow ?? Theme.wood
        wood.lineWidth = 2.4
        wood.lineCap = .round
        return Shape.group([
            Shape.roundedRect(CGRect(x: -7, y: feet + 1, width: 14, height: 17), radius: 4, fill: cloth),
            Shape.roundedRect(CGRect(x: 1, y: feet + 1, width: 6, height: 17), radius: 3, fill: cloth.shaded(0.8)),
            Shape.ellipse(width: 14, height: 14, fill: Theme.skin, at: CGPoint(x: 0, y: feet + 23)),
            Shape.polygon([CGPoint(x: -9, y: feet + 23), CGPoint(x: 9, y: feet + 24), CGPoint(x: 3, y: feet + 35), CGPoint(x: -5, y: feet + 33)], fill: cloth.shaded(0.9)),
            wood
        ])
    }

    /// A hanging cloth in the color of the current look.
    private static func banner(tier: SkinTier, top: CGFloat) -> SKNode {
        func point(_ along: Double, _ z: CGFloat) -> CGPoint { IsoProjection.point(Vec2(0.4, along), height: z) }
        return Shape.polygon([point(0.3, top), point(0.12, top), point(0.12, top - 20), point(0.21, top - 26), point(0.3, top - 20)],
                             fill: tier.trim, stroke: tier.trim.shaded(0.6), lineWidth: 0.8)
    }
}
