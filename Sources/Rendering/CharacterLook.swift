import SpriteKit

/// Describes how a character is drawn. Add a case or change colors to reskin the cast.
struct CharacterLook {
    enum Headgear: String { case strawHat, helmet, hood, plume, goggles, veil, horns, spikes, crown }
    enum Weapon: String { case sickle, fork, bow, sword, flask, staff, club, dagger, maul }

    let name: String
    let body: UIColor
    let skin: UIColor
    let headgear: Headgear
    let weapon: Weapon
    let scale: CGFloat
    let tier: SkinTier

    /// Combines a character's base design with the skin tier it wears.
    private init(name: String, body: UInt32, skin: UIColor, headgear: Headgear, weapon: Weapon, scale: CGFloat, tier: SkinTier) {
        self.name = name
        self.body = tier.cloth(UIColor(hex: body))
        self.skin = tier.skin(skin)
        self.headgear = headgear
        self.weapon = weapon
        self.scale = scale * tier.scale
        self.tier = tier
    }

    static func hero(tier: Int) -> CharacterLook {
        CharacterLook(name: "hero", body: 0x2A9D8F, skin: Theme.skin, headgear: .strawHat, weapon: .sickle, scale: 1.15,
                      tier: SkinTier(index: tier, side: .ally))
    }

    static func unit(_ kind: UnitKind, tier: Int) -> CharacterLook {
        let skinTier = SkinTier(index: tier, side: .ally)
        switch kind {
        case .militia:
            return CharacterLook(name: kind.rawValue, body: 0x4A6FD8, skin: Theme.skin,
                                 headgear: .helmet, weapon: .fork, scale: 0.95, tier: skinTier)
        case .archer:
            return CharacterLook(name: kind.rawValue, body: 0x3F9B5A, skin: Theme.skin,
                                 headgear: .hood, weapon: .bow, scale: 0.92, tier: skinTier)
        case .guardian:
            return CharacterLook(name: kind.rawValue, body: 0x8D99AE, skin: Theme.skin,
                                 headgear: .plume, weapon: .sword, scale: 1.3, tier: skinTier)
        case .alchemist:
            return CharacterLook(name: kind.rawValue, body: 0xD97B3A, skin: Theme.skin,
                                 headgear: .goggles, weapon: .flask, scale: 0.98, tier: skinTier)
        case .healer:
            return CharacterLook(name: kind.rawValue, body: 0xF2EBDD, skin: Theme.skin,
                                 headgear: .veil, weapon: .staff, scale: 0.98, tier: skinTier)
        }
    }

    static func enemy(_ kind: EnemyKind, tier: Int) -> CharacterLook {
        let skinTier = SkinTier(index: tier, side: .enemy)
        switch kind {
        case .raider:
            return CharacterLook(name: kind.rawValue, body: 0x7B2D8B, skin: UIColor(hex: 0xC583D6),
                                 headgear: .horns, weapon: .club, scale: 0.95, tier: skinTier)
        case .runner:
            return CharacterLook(name: kind.rawValue, body: 0xD1495B, skin: UIColor(hex: 0xFF9B85),
                                 headgear: .spikes, weapon: .dagger, scale: 0.78, tier: skinTier)
        case .brute:
            return CharacterLook(name: kind.rawValue, body: 0x5A1E3C, skin: UIColor(hex: 0xB0476B),
                                 headgear: .horns, weapon: .club, scale: 1.65, tier: skinTier)
        case .boss:
            return CharacterLook(name: kind.rawValue, body: 0x38204F, skin: UIColor(hex: 0x9C5FC4),
                                 headgear: .crown, weapon: .maul, scale: 2.45, tier: skinTier)
        }
    }

    static func fighter(_ kind: FighterKind, tier: Int) -> CharacterLook {
        switch kind {
        case .unit(let unit): return .unit(unit, tier: tier)
        case .enemy(let enemy): return .enemy(enemy, tier: tier)
        }
    }
}

@MainActor
extension CharacterLook {
    func drawTorso() -> SKNode {
        var parts: [SKNode] = []
        if let aura = tier.aura {
            parts.append(Shape.soft(width: 74, height: 84, color: aura, alpha: 0.5, at: CGPoint(x: 0, y: 26)))
        }
        if tier.hasWings { parts += drawWings() }
        if let cape = tier.cape {
            parts.append(Shape.polygon([
                CGPoint(x: -3, y: 25), CGPoint(x: -9, y: 24), CGPoint(x: -20, y: 5), CGPoint(x: -13, y: 7), CGPoint(x: -8, y: 3), CGPoint(x: -3, y: 7)
            ], fill: cape))
        }
        parts += drawGear()
        parts += [
            Shape.roundedRect(CGRect(x: -9, y: 7, width: 18, height: 19), radius: 7, fill: body),
            Shape.roundedRect(CGRect(x: -9, y: 7, width: 7, height: 19), radius: 3.5, fill: body.shaded(0.82)),
            Shape.roundedRect(CGRect(x: -9, y: 11, width: 18, height: 3.5), radius: 1, fill: tier.trim)
        ]
        if tier.hasEmblem {
            parts.append(Shape.polygon([CGPoint(x: 3, y: 24), CGPoint(x: 7, y: 20), CGPoint(x: 3, y: 15.5), CGPoint(x: -1, y: 20)], fill: tier.trim))
        }
        if tier.hasShoulders {
            parts.append(Shape.ellipse(width: 10, height: 8, fill: tier.metal, at: CGPoint(x: -8, y: 23)))
            parts.append(Shape.ellipse(width: 10, height: 8, fill: tier.metal.shaded(0.88), at: CGPoint(x: 9, y: 23)))
        }
        parts.append(Shape.ellipse(width: 21, height: 20, fill: skin, at: CGPoint(x: 0, y: 32)))
        // Eyes sit towards +x because every character is drawn facing right.
        for x: CGFloat in [2, 8] {
            parts.append(Shape.ellipse(width: 3.4, height: 4.6, fill: tier.eyes, at: CGPoint(x: x, y: 32)))
            parts.append(Shape.ellipse(width: 1.2, height: 1.6, fill: .white, at: CGPoint(x: x + 0.5, y: 33.2)))
        }
        parts += drawHeadgear()
        if tier.hasCrest { parts.append(drawCrest()) }
        return Shape.group(parts)
    }

    /// Things worn behind the body that give some characters their own outline.
    private func drawGear() -> [SKNode] {
        switch headgear {
        case .goggles:
            // A barrel of ingredients on the back.
            return [
                Shape.roundedRect(CGRect(x: -20, y: 7, width: 15, height: 22), radius: 5, fill: Theme.trunk),
                Shape.roundedRect(CGRect(x: -20, y: 12, width: 15, height: 2.5), radius: 1, fill: tier.metal),
                Shape.roundedRect(CGRect(x: -20, y: 22, width: 15, height: 2.5), radius: 1, fill: tier.metal),
                Shape.ellipse(width: 9, height: 9, fill: Theme.potion, at: CGPoint(x: -13, y: 31))
            ]
        case .veil:
            // A long robe down to the feet.
            return [Shape.polygon([CGPoint(x: -7, y: 20), CGPoint(x: 7, y: 20), CGPoint(x: 14, y: 0), CGPoint(x: -14, y: 0)], fill: body.shaded(0.9))]
        case .crown:
            // Spiked shoulders.
            return [-1, 1].map { (side: CGFloat) in
                Shape.polygon([CGPoint(x: side * 4, y: 27), CGPoint(x: side * 12, y: 34), CGPoint(x: side * 14, y: 27),
                               CGPoint(x: side * 21, y: 30), CGPoint(x: side * 16, y: 17), CGPoint(x: side * 6, y: 15)], fill: tier.metal.shaded(0.8))
            }
        default:
            return []
        }
    }

    private func drawWings() -> [SKNode] {
        [-1, 1].map { (side: CGFloat) in
            Shape.polygon([
                CGPoint(x: side * 5, y: 22), CGPoint(x: side * 17, y: 39), CGPoint(x: side * 31, y: 43), CGPoint(x: side * 26, y: 31),
                CGPoint(x: side * 28, y: 24), CGPoint(x: side * 20, y: 21), CGPoint(x: side * 19, y: 14), CGPoint(x: side * 9, y: 14)
            ], fill: tier.trim)
        }
    }

    /// A small crown for allies, a glowing jewel for enemies.
    private func drawCrest() -> SKNode {
        let base: CGFloat = headgear == .strawHat ? 48 : 45
        if tier.side == .enemy {
            return Shape.polygon([CGPoint(x: 1, y: 36), CGPoint(x: 5, y: 40), CGPoint(x: 1, y: 46), CGPoint(x: -3, y: 40)], fill: tier.trim, stroke: .white, lineWidth: 0.8)
        }
        return Shape.polygon([
            CGPoint(x: -8, y: base), CGPoint(x: -9, y: base + 8), CGPoint(x: -4, y: base + 4), CGPoint(x: 0, y: base + 10),
            CGPoint(x: 4, y: base + 4), CGPoint(x: 9, y: base + 8), CGPoint(x: 8, y: base)
        ], fill: tier.trim, stroke: tier.trim.shaded(0.7), lineWidth: 0.8)
    }

    func drawLeg() -> SKNode {
        Shape.roundedRect(CGRect(x: -3, y: -9, width: 6.5, height: 11), radius: 3, fill: Theme.pants)
    }

    func drawWeapon() -> SKNode {
        guard let glow = tier.weaponGlow else { return drawBareWeapon() }
        return Shape.group([Shape.soft(width: 26, height: 44, color: glow, alpha: 0.75, at: CGPoint(x: 0, y: 14)), drawBareWeapon()])
    }

    private func drawBareWeapon() -> SKNode {
        switch weapon {
        case .sickle:
            let blade = CGMutablePath()
            blade.addArc(center: CGPoint(x: 6, y: 13), radius: 9, startAngle: .pi * 0.9, endAngle: -.pi * 0.35, clockwise: true)
            blade.addQuadCurve(to: CGPoint(x: -2.5, y: 15), control: CGPoint(x: 7, y: 21))
            blade.closeSubpath()
            let shape = SKShapeNode(path: blade)
            shape.fillColor = tier.metal
            shape.strokeColor = .clear
            shape.lineWidth = 0
            return Shape.group([Shape.line([.zero, CGPoint(x: -2, y: 14)], color: Theme.wood, width: 3.5), shape])
        case .fork:
            return Shape.group([
                Shape.line([CGPoint(x: 0, y: -10), CGPoint(x: 0, y: 22)], color: Theme.wood, width: 3),
                Shape.line([CGPoint(x: -5, y: 30), CGPoint(x: -5, y: 22), CGPoint(x: 5, y: 22), CGPoint(x: 5, y: 30)], color: tier.metal, width: 2.5),
                Shape.line([CGPoint(x: 0, y: 22), CGPoint(x: 0, y: 31)], color: tier.metal, width: 2.5)
            ])
        case .bow:
            let arc = CGMutablePath()
            arc.addArc(center: CGPoint(x: -6, y: 2), radius: 14, startAngle: -1.1, endAngle: 1.1, clockwise: false)
            let shape = SKShapeNode(path: arc)
            shape.strokeColor = tier.art == 0 ? Theme.wood : tier.metal
            shape.fillColor = .clear
            shape.lineWidth = 3
            return Shape.group([
                Shape.line([CGPoint(x: 0.4, y: -10.5), CGPoint(x: 0.4, y: 14.5)], color: tier.weaponGlow ?? .white, width: 1),
                shape
            ])
        case .sword:
            return Shape.group([
                Shape.polygon([CGPoint(x: -2.5, y: 4), CGPoint(x: 2.5, y: 4), CGPoint(x: 2.5, y: 24), CGPoint(x: 0, y: 29), CGPoint(x: -2.5, y: 24)], fill: tier.metal),
                Shape.line([CGPoint(x: -5, y: 4), CGPoint(x: 5, y: 4)], color: Theme.coin, width: 3)
            ])
        case .club:
            return Shape.polygon([CGPoint(x: -2, y: -4), CGPoint(x: 2, y: -4), CGPoint(x: 5, y: 17), CGPoint(x: 0, y: 21), CGPoint(x: -5, y: 17)], fill: tier.art == 0 ? Theme.wood : tier.metal)
        case .flask:
            return Shape.group([
                Shape.soft(width: 26, height: 26, color: Theme.potion, alpha: 0.5, at: CGPoint(x: 0, y: 6)),
                Shape.roundedRect(CGRect(x: -2.5, y: 9, width: 5, height: 9), radius: 1.5, fill: Theme.machineAccent),
                Shape.ellipse(width: 15, height: 15, fill: Theme.potion, at: CGPoint(x: 0, y: 5)),
                Shape.ellipse(width: 4, height: 5, fill: UIColor.white.withAlphaComponent(0.8), at: CGPoint(x: -3, y: 8))
            ])
        case .staff:
            return Shape.group([
                Shape.line([CGPoint(x: 0, y: -14), CGPoint(x: 0, y: 25)], color: tier.art == 0 ? Theme.wood : tier.metal, width: 3),
                Shape.soft(width: 30, height: 30, color: Theme.positive, alpha: 0.65, at: CGPoint(x: 0, y: 30)),
                Shape.roundedRect(CGRect(x: -2, y: 23, width: 4, height: 14), radius: 1.5, fill: Theme.positive),
                Shape.roundedRect(CGRect(x: -7, y: 28, width: 14, height: 4), radius: 1.5, fill: Theme.positive)
            ])
        case .maul:
            return Shape.group([
                Shape.line([CGPoint(x: 0, y: -8), CGPoint(x: 0, y: 22)], color: Theme.wood, width: 4),
                Shape.roundedRect(CGRect(x: -11, y: 17, width: 22, height: 13), radius: 3, fill: tier.metal.shaded(0.75)),
                Shape.roundedRect(CGRect(x: -11, y: 22, width: 22, height: 3), radius: 1, fill: tier.trim)
            ])
        case .dagger:
            return Shape.polygon([CGPoint(x: -2, y: 0), CGPoint(x: 2, y: 0), CGPoint(x: 0, y: 14)], fill: tier.metal)
        }
    }

    private func drawHeadgear() -> [SKNode] {
        switch headgear {
        case .strawHat:
            return [
                Shape.ellipse(width: 34, height: 11, fill: Theme.cropRipe, at: CGPoint(x: 0, y: 39)),
                Shape.roundedRect(CGRect(x: -9, y: 39, width: 18, height: 10), radius: 5, fill: Theme.cropTip),
                Shape.roundedRect(CGRect(x: -9, y: 39, width: 18, height: 3.5), radius: 1, fill: Theme.bundleBand)
            ]
        case .helmet:
            return [Shape.roundedRect(CGRect(x: -11, y: 36, width: 22, height: 10), radius: 5, fill: tier.metal)]
        case .hood:
            return [Shape.polygon([CGPoint(x: -12, y: 30), CGPoint(x: -10, y: 42), CGPoint(x: -4, y: 49), CGPoint(x: 10, y: 42), CGPoint(x: 11, y: 37), CGPoint(x: -3, y: 37)], fill: body.shaded(0.8))]
        case .plume:
            return [
                Shape.ellipse(width: 8, height: 16, fill: tier.art == 0 ? Theme.roof : tier.trim, at: CGPoint(x: -5, y: 48)),
                Shape.roundedRect(CGRect(x: -12, y: 35, width: 24, height: 11), radius: 5, fill: tier.metal),
                Shape.roundedRect(CGRect(x: 6, y: 8, width: 11, height: 17), radius: 4, fill: Theme.roof, stroke: tier.metal, lineWidth: 2)
            ]
        case .goggles:
            return [
                Shape.roundedRect(CGRect(x: -11, y: 35, width: 22, height: 11), radius: 6, fill: Theme.trunk),
                Shape.roundedRect(CGRect(x: -11, y: 35, width: 22, height: 3.5), radius: 1, fill: tier.trim),
                Shape.ellipse(width: 9, height: 9, fill: tier.metal, at: CGPoint(x: 0, y: 40)),
                Shape.ellipse(width: 9, height: 9, fill: tier.metal, at: CGPoint(x: 8, y: 40)),
                Shape.ellipse(width: 6, height: 6, fill: Theme.gem, at: CGPoint(x: 0, y: 40)),
                Shape.ellipse(width: 6, height: 6, fill: Theme.gem, at: CGPoint(x: 8, y: 40))
            ]
        case .veil:
            return [
                Shape.polygon([CGPoint(x: -4, y: 43), CGPoint(x: -12, y: 38), CGPoint(x: -15, y: 20), CGPoint(x: -8, y: 24), CGPoint(x: -5, y: 34)], fill: body),
                Shape.roundedRect(CGRect(x: -11, y: 36, width: 21, height: 8), radius: 4, fill: body),
                Shape.roundedRect(CGRect(x: 1, y: 38, width: 7, height: 2.4), radius: 1, fill: Theme.positive),
                Shape.roundedRect(CGRect(x: 3.3, y: 35.7, width: 2.4, height: 7), radius: 1, fill: Theme.positive)
            ]
        case .crown:
            return [
                Shape.polygon([CGPoint(x: -9, y: 36), CGPoint(x: -3, y: 42), CGPoint(x: -14, y: 47), CGPoint(x: -19, y: 57), CGPoint(x: -19, y: 44)], fill: Theme.machineAccent),
                Shape.polygon([CGPoint(x: 9, y: 36), CGPoint(x: 3, y: 42), CGPoint(x: 14, y: 47), CGPoint(x: 19, y: 57), CGPoint(x: 19, y: 44)], fill: Theme.machineAccent),
                Shape.polygon([CGPoint(x: -9, y: 38), CGPoint(x: -9, y: 47), CGPoint(x: -4, y: 43), CGPoint(x: 0, y: 50), CGPoint(x: 4, y: 43),
                               CGPoint(x: 9, y: 47), CGPoint(x: 9, y: 38)], fill: Theme.coin)
            ]
        case .horns:
            return [
                Shape.polygon([CGPoint(x: -10, y: 36), CGPoint(x: -4, y: 41), CGPoint(x: -12, y: 48)], fill: Theme.machineAccent),
                Shape.polygon([CGPoint(x: 10, y: 36), CGPoint(x: 4, y: 41), CGPoint(x: 12, y: 48)], fill: Theme.machineAccent)
            ]
        case .spikes:
            return [Shape.polygon([CGPoint(x: -10, y: 36), CGPoint(x: -9, y: 47), CGPoint(x: -3, y: 42), CGPoint(x: 0, y: 50), CGPoint(x: 4, y: 42), CGPoint(x: 10, y: 45), CGPoint(x: 9, y: 36)], fill: body)]
        }
    }
}
