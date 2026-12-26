import SpriteKit

/// Describes how a character is drawn. Add a case or change colors to reskin the cast.
struct CharacterLook {
    enum Headgear: String { case strawHat, festiveHat, helmet, hood, plume, goggles, veil, horns, spikes, crown }
    enum Weapon: String { case sickle, spear, bow, sword, flask, staff, axe, torch, club, maul }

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

    /// `isFestive` is the skin from the shop. It only changes the look.
    static func hero(tier: Int, isFestive: Bool = false) -> CharacterLook {
        if isFestive {
            return CharacterLook(name: "hero.festive", body: 0x7B2F6E, skin: Theme.skin, headgear: .festiveHat, weapon: .sickle, scale: 1.12,
                                 tier: SkinTier(index: tier, side: .ally))
        }
        return CharacterLook(name: "hero", body: 0x2F7D74, skin: Theme.skin, headgear: .strawHat, weapon: .sickle, scale: 1.12,
                      tier: SkinTier(index: tier, side: .ally))
    }

    /// The second farmer: same tools, different clothes, so nobody mixes them up.
    static func helper(tier: Int) -> CharacterLook {
        CharacterLook(name: "helper", body: 0x8C4F3A, skin: Theme.skin, headgear: .strawHat, weapon: .sickle, scale: 1.04,
                      tier: SkinTier(index: tier, side: .ally))
    }

    static func unit(_ kind: UnitKind, tier: Int) -> CharacterLook {
        let skinTier = SkinTier(index: tier, side: .ally)
        switch kind {
        case .militia:
            return CharacterLook(name: kind.rawValue, body: 0x3F5F9E, skin: Theme.skin,
                                 headgear: .helmet, weapon: .spear, scale: 0.97, tier: skinTier)
        case .archer:
            return CharacterLook(name: kind.rawValue, body: 0x3E6F47, skin: Theme.skin,
                                 headgear: .hood, weapon: .bow, scale: 0.92, tier: skinTier)
        case .guardian:
            return CharacterLook(name: kind.rawValue, body: 0x6F7C90, skin: Theme.skin,
                                 headgear: .plume, weapon: .sword, scale: 1.24, tier: skinTier)
        case .alchemist:
            return CharacterLook(name: kind.rawValue, body: 0xA9633A, skin: Theme.skin,
                                 headgear: .goggles, weapon: .flask, scale: 0.98, tier: skinTier)
        case .healer:
            return CharacterLook(name: kind.rawValue, body: 0xD8CEB9, skin: Theme.skin,
                                 headgear: .veil, weapon: .staff, scale: 0.98, tier: skinTier)
        }
    }

    static func enemy(_ kind: EnemyKind, tier: Int) -> CharacterLook {
        let skinTier = SkinTier(index: tier, side: .enemy)
        switch kind {
        case .raider:
            return CharacterLook(name: kind.rawValue, body: 0x54335E, skin: UIColor(hex: 0x9A7F9F),
                                 headgear: .horns, weapon: .axe, scale: 0.97, tier: skinTier)
        case .runner:
            return CharacterLook(name: kind.rawValue, body: 0x943B40, skin: UIColor(hex: 0xC08E76),
                                 headgear: .spikes, weapon: .torch, scale: 0.84, tier: skinTier)
        case .brute:
            return CharacterLook(name: kind.rawValue, body: 0x46273A, skin: UIColor(hex: 0x96606C),
                                 headgear: .horns, weapon: .club, scale: 1.55, tier: skinTier)
        case .boss:
            return CharacterLook(name: kind.rawValue, body: 0x2F2140, skin: UIColor(hex: 0x84609A),
                                 headgear: .crown, weapon: .maul, scale: 2.3, tier: skinTier)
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
    /// The baked pictures of one character, shared by everyone who looks the same.
    var torsoPicture: Picture { Picture(key: "torso.\(name).\(tier.key)", finish: .figure) { drawTorso() } }
    var weaponPicture: Picture { Picture(key: "weapon.\(weapon.rawValue).\(tier.key)", finish: .figure) { drawWeapon() } }

    /// Feet are at 0, the hips at 12, the shoulders at 29. Clothes have folds, a belt and a shaded side.
    func drawTorso() -> SKNode {
        var parts: [SKNode] = []
        if let aura = tier.aura { parts.append(Shape.soft(width: 66, height: 76, color: aura, alpha: 0.2, at: CGPoint(x: 0, y: 28))) }
        parts.append(drawBack())
        parts += drawClothes()
        if tier.hasShoulders {
            // Breastplate and the far shoulder guard.
            parts.append(Shape.poly([(-5, 29), (6.5, 29), (7.5, 20), (1.5, 17.5), (-5, 20)], tier.metal))
            parts.append(Shape.stroke([(1.5, 28.5), (1.5, 18.5)], tier.metal.shaded(0.7), 1))
            parts.append(Shape.oval(9.5, 7, tier.metal.shaded(0.8), -8, 27.5))
        }
        if tier.hasEmblem { parts.append(Shape.poly([(1.5, 27.5), (5, 24), (1.5, 20.5), (-2, 24)], tier.trim)) }
        // Near arm and hand.
        parts.append(Shape.stroke([(7, 26.5), (11.5, 22), (11, 18)], body.shaded(0.92), 5.5))
        parts.append(Shape.oval(5.5, 5.5, skin, 11, 17.5))
        if tier.hasShoulders {
            parts.append(Shape.oval(10.5, 7.5, tier.metal, 7.5, 27.5))
            parts.append(Shape.stroke([(3.5, 26), (11.5, 26)], tier.metal.shaded(0.7), 1))
        }
        parts.append(Shape.bar(-3, 26.5, 7, 5, 1, skin.shaded(0.75)))
        parts.append(drawHead())
        if headgear == .plume { parts += drawShield() }
        return Shape.group(parts)
    }

    private func drawClothes() -> [SKNode] {
        let dark = body.shaded(0.7)
        let skirt = headgear == .veil
            ? Shape.poly([(-8, 16), (8, 16), (12, 1), (-12, 1)], body.shaded(0.92))
            : Shape.poly([(-8, 16), (8, 16), (10, 8), (4, 9.5), (0, 7.5), (-4, 9.5), (-10, 8)], dark)
        return [
            Shape.stroke([(-7, 26), (-10, 19), (-7, 15)], dark, 5.5), // Far arm
            skirt,
            Shape.poly([(-9.5, 28), (-6, 30), (6, 30), (9.5, 28), (8, 14), (-8, 14)], body),
            Shape.poly([(-9.5, 28), (-6, 30), (-3, 30), (-4, 14), (-8, 14)], body.shaded(0.78)),
            Shape.stroke([(4, 27), (3, 18)], body.shaded(0.82), 1),
            Shape.bar(-8.5, 14, 17, 3.4, 1, Theme.trunk),
            Shape.bar(-1.5, 13.6, 4.4, 4.2, 0.8, tier.art == 0 ? Theme.coinDark : tier.trim)
        ]
    }

    /// Everything worn behind the body: spikes, cape and gear.
    private func drawBack() -> SKNode {
        var parts: [SKNode] = []
        if tier.hasSpikes {
            for side: CGFloat in [-1, 1] {
                parts.append(Shape.poly([(5, 22), (11, 35), (13, 28), (21, 32), (17, 22), (9, 17)], tier.trim.shaded(0.85), mirror: side))
            }
        }
        if let cape = tier.cape {
            parts.append(Shape.poly([(-3, 25), (-9, 24), (-19, 0), (-13, 2), (-8, -2), (-3, 5)], cape))
            parts.append(Shape.stroke([(-7, 22), (-13, 3)], cape.shaded(0.65), 1.4))
        }
        parts += drawGear()
        let back = Shape.group(parts)
        back.position.y = 3
        return Shape.group([back])
    }

    /// Things that give some characters their own outline.
    private func drawGear() -> [SKNode] {
        switch headgear {
        case .goggles:
            // A barrel of ingredients on the back.
            return [
                Shape.bar(-20, 7, 14, 21, 4, Theme.trunk),
                Shape.bar(-20, 11, 14, 2.5, 1, tier.metal),
                Shape.bar(-20, 21, 14, 2.5, 1, tier.metal),
                Shape.oval(8, 8, Theme.potion, -13, 30)
            ]
        case .festiveHat:
            // A short cape with a golden hem.
            return [
                Shape.poly([(4, 26), (-8, 27), (-17, 6), (-9, 2), (3, 6)], Theme.leaf),
                Shape.stroke([(-17, 6), (-9, 2), (3, 6)], Theme.coin, 2),
                Shape.stroke([(-7, 24), (-12, 7)], Theme.leaf.shaded(0.7), 1.2)
            ]
        case .crown:
            // Spiked shoulders.
            return [-1, 1].map { (side: CGFloat) in
                Shape.poly([(4, 27), (12, 34), (14, 27), (21, 30), (16, 17), (6, 15)], tier.metal.shaded(0.7), mirror: side)
            }
        case .hood:
            var quiver: [SKNode] = [Shape.bar(-3.5, -9, 7, 18, 2, Theme.trunk)]
            for x: CGFloat in [-2, 0.5, 2.5] { quiver.append(Shape.stroke([(x, 9), (x, 14)], Theme.machineAccent, 1.3)) }
            let node = Shape.group(quiver)
            node.position = CGPoint(x: -10, y: 17)
            node.zRotation = 0.35
            return [Shape.group([node])]
        default:
            return []
        }
    }

    /// Drawn in its own larger space and then made smaller, so faces keep their detail.
    private func drawHead() -> SKNode {
        var parts: [SKNode] = [
            Shape.bar(-9.5, 22.5, 19, 20, 8.5, skin),
            Shape.poly([(-9.5, 40), (-9.5, 27), (-5, 23), (-3, 40)], skin.shaded(0.8))
        ]
        if headgear != .plume { parts += drawFace() }
        parts += drawHeadgear()
        if tier.hasCrest { parts.append(drawCrest()) }
        let head = Shape.group(parts)
        head.setScale(0.8)
        head.position.y = 10
        return Shape.group([head])
    }

    /// Everyone looks towards +x. Enemies frown.
    private func drawFace() -> [SKNode] {
        let isAlly = tier.side == .ally
        var parts: [SKNode] = [Shape.poly([(8.5, 33), (12, 29.5), (8.5, 28.5)], skin)]
        if headgear != .spikes { parts.append(Shape.stroke([(4, 26.3), (8, 26.6)], skin.shaded(0.6), 1.2)) }
        for x: CGFloat in [2, 7] {
            if !isAlly { parts.append(Shape.oval(5.4, 4.6, skin.shaded(0.55), x, 33)) }
            parts.append(Shape.oval(2.6, isAlly ? 3.2 : 2.4, tier.eyes, x, 33))
        }
        let brow = skin.shaded(0.5)
        parts.append(Shape.stroke([(0, isAlly ? 36 : 35.2), (3.6, isAlly ? 36 : 34.6)], brow, 1.3))
        parts.append(Shape.stroke([(5.6, isAlly ? 36 : 34.6), (9, isAlly ? 36 : 35.6)], brow, 1.3))
        return parts
    }

    /// A small crown for allies, a glowing jewel for enemies.
    private func drawCrest() -> SKNode {
        if tier.side == .enemy {
            return Shape.poly([(1, 36), (5, 40), (1, 46), (-3, 40)], tier.trim, stroke: .white, width: 0.8)
        }
        let crown = Shape.poly([(-8, 0), (-9, 8), (-4, 4), (0, 10), (4, 4), (9, 8), (8, 0)], tier.trim, stroke: tier.trim.shaded(0.7), width: 0.8)
        crown.position.y = headgear == .strawHat || headgear == .festiveHat ? 48 : 45
        return Shape.group([crown])
    }

    private func drawShield() -> [SKNode] {
        [
            Shape.poly([(4, 27), (17, 27), (17, 16), (10.5, 8), (4, 16)], Theme.roof, stroke: tier.metal, width: 2),
            Shape.poly([(10.5, 25), (13.5, 19), (10.5, 12), (7.5, 19)], tier.art == 0 ? Theme.machineAccent : tier.trim)
        ]
    }

    func drawLeg() -> SKNode {
        Shape.group([
            Shape.bar(-3.2, -9, 6.4, 13, 2.5, Theme.pants),
            Shape.stroke([(-1.5, 1), (-1.5, -5)], Theme.pants.shaded(1.35), 1.2),
            Shape.bar(-3.6, -12, 9, 5, 2, Theme.trunk),
            Shape.bar(-3.6, -8.5, 7.4, 2.2, 0.8, Theme.trunk.shaded(1.4))
        ])
    }

    // MARK: Weapons

    func drawWeapon() -> SKNode {
        guard let glow = tier.weaponGlow else { return Shape.group(drawBareWeapon()) }
        return Shape.group([Shape.soft(width: 24, height: 40, color: glow, alpha: 0.4, at: CGPoint(x: 0, y: 14))] + drawBareWeapon())
    }

    private func drawBareWeapon() -> [SKNode] {
        let metal = tier.metal, wood = Theme.wood
        switch weapon {
        case .sickle:
            let blade = CGMutablePath()
            blade.addArc(center: CGPoint(x: 6, y: 13), radius: 9, startAngle: .pi * 0.9, endAngle: -.pi * 0.35, clockwise: true)
            blade.addQuadCurve(to: CGPoint(x: -2.5, y: 15), control: CGPoint(x: 7, y: 21))
            blade.closeSubpath()
            let shape = SKShapeNode(path: blade)
            shape.fillColor = metal
            shape.strokeColor = .clear
            shape.lineWidth = 0
            return [Shape.stroke([(0, 0), (-2, 14)], wood, 3.5), shape]
        case .spear:
            return [
                Shape.stroke([(0, -14), (0, 26)], wood, 2.8),
                Shape.poly([(-3.6, 25), (0, 38), (3.6, 25), (0, 22)], metal),
                Shape.stroke([(0, 24), (0, 35)], metal.shaded(0.7), 1),
                Shape.bar(-2.2, 20.5, 4.4, 3, 0.8, tier.trim)
            ]
        case .axe:
            return [
                Shape.stroke([(0, -8), (0, 20)], wood, 3),
                Shape.poly([(1, 19), (10, 23), (11, 14), (8, 9), (1, 12)], metal),
                Shape.stroke([(10, 22), (10.6, 14), (8, 10)], metal.shaded(1.3), 1.2)
            ]
        case .torch:
            return [
                Shape.stroke([(0, -6), (0, 12)], wood, 3),
                Shape.soft(width: 40, height: 40, color: Theme.warning, alpha: 0.6, at: CGPoint(x: 0, y: 18)),
                Shape.poly([(-4.5, 11), (4.5, 11), (5, 18), (0, 29), (-5, 19)], Theme.warning),
                Shape.poly([(-2.2, 12), (2.2, 12), (0, 22)], Theme.windowLit)
            ]
        case .bow:
            let arc = CGMutablePath()
            arc.addArc(center: CGPoint(x: -6, y: 2), radius: 14, startAngle: -1.1, endAngle: 1.1, clockwise: false)
            let shape = SKShapeNode(path: arc)
            shape.strokeColor = tier.art == 0 ? wood : metal
            shape.fillColor = .clear
            shape.lineWidth = 3
            return [Shape.stroke([(0.4, -10.5), (0.4, 14.5)], tier.weaponGlow ?? .white, 1), shape]
        case .sword:
            return [
                Shape.bar(-1.6, -5, 3.2, 9, 1, Theme.trunk),
                Shape.poly([(-2.8, 4), (2.8, 4), (2.6, 26), (0, 31), (-2.6, 26)], metal),
                Shape.stroke([(0, 6), (0, 25)], metal.shaded(0.72), 1.2),
                Shape.stroke([(-5.5, 4), (5.5, 4)], Theme.coinDark, 2.6)
            ]
        case .club:
            var parts: [SKNode] = [Shape.poly([(-2, -6), (2, -6), (5.5, 16), (0, 21), (-5.5, 16)], tier.art == 0 ? wood : metal)]
            let spikes: [(CGFloat, CGFloat)] = [(-5, 13), (5, 11), (-3, 7), (4, 17)]
            for (x, y) in spikes { parts.append(Shape.poly([(x - 1.5, y - 2), (x * 1.9, y + 1), (x + 1.5, y + 2)], Theme.steel)) }
            return parts
        case .flask:
            return [
                Shape.soft(width: 26, height: 26, color: Theme.potion, alpha: 0.5, at: CGPoint(x: 0, y: 6)),
                Shape.bar(-2.5, 9, 5, 9, 1.5, Theme.machineAccent),
                Shape.oval(15, 15, Theme.potion, 0, 5),
                Shape.oval(4, 5, UIColor.white.withAlphaComponent(0.8), -3, 8)
            ]
        case .staff:
            return [
                Shape.stroke([(0, -14), (0, 25)], tier.art == 0 ? wood : metal, 3),
                Shape.soft(width: 30, height: 30, color: Theme.positive, alpha: 0.65, at: CGPoint(x: 0, y: 30)),
                Shape.bar(-2, 23, 4, 14, 1.5, Theme.positive),
                Shape.bar(-7, 28, 14, 4, 1.5, Theme.positive)
            ]
        case .maul:
            return [
                Shape.stroke([(0, -8), (0, 22)], wood, 4),
                Shape.bar(-11, 17, 22, 13, 3, metal.shaded(0.75)),
                Shape.bar(-11, 22, 22, 3, 1, tier.trim)
            ]
        }
    }

    // MARK: Headgear

    private func drawHeadgear() -> [SKNode] {
        let metal = tier.metal, bone = Theme.machineAccent.shaded(0.85)
        switch headgear {
        case .strawHat:
            return [
                Shape.oval(36, 10, Theme.cropRipe.shaded(0.85), 0, 38),
                Shape.oval(33, 8, Theme.cropRipe, 0, 39),
                Shape.bar(-9, 39, 18, 10, 5, Theme.cropRipe),
                Shape.bar(-9, 39.5, 18, 3.5, 1, Theme.bundleBand),
                Shape.stroke([(-13, 39.5), (-5, 41)], Theme.cropTip, 1)
            ]
        case .festiveHat:
            // Green felt, a garland of flowers and a red feather.
            var parts: [SKNode] = [
                Shape.poly([(-9, 45), (-15, 60), (-20, 62), (-17, 50), (-12, 42)], Theme.danger),
                Shape.stroke([(-10, 44), (-18, 60)], Theme.danger.shaded(0.7), 1),
                Shape.oval(37, 10, Theme.leaf.shaded(0.75), 0, 38),
                Shape.oval(34, 8, Theme.leaf, 0, 39),
                Shape.bar(-9.5, 39, 19, 13, 6, Theme.leaf.shaded(1.1)),
                Shape.bar(-9.5, 39.5, 19, 3.5, 1, Theme.coin)
            ]
            for (index, x) in [CGFloat(-7), -2, 3, 8].enumerated() {
                parts.append(Shape.oval(5, 5, Theme.flowers[index % Theme.flowers.count], x, 41))
                parts.append(Shape.oval(1.8, 1.8, Theme.coinDark, x, 41))
            }
            return parts
        case .helmet:
            return [
                Shape.bar(-11, 36, 22, 12, 9, metal),
                Shape.bar(-14, 35, 28, 4, 2, metal.shaded(0.75)),
                Shape.bar(5, 29, 3, 8, 1, metal.shaded(0.85)),
                Shape.stroke([(0, 38), (0, 47)], metal.shaded(0.7), 1.2)
            ]
        case .hood:
            return [
                Shape.poly([(-13, 21), (-12, 40), (-5, 49), (8, 45), (12, 38), (-1, 38), (-5, 30), (-4, 21)], body.shaded(0.72)),
                Shape.stroke([(-1, 38), (-5, 30), (-4, 22)], body.shaded(1.15), 1.4)
            ]
        case .plume:
            // A closed helmet with a visor.
            return [
                Shape.poly([(-2, 46), (-6, 57), (-17, 52), (-18, 40), (-11, 44)], tier.art == 0 ? Theme.bundleBand : tier.trim),
                Shape.bar(-12, 23, 24, 25, 9, metal),
                Shape.bar(0, 31, 12, 3.2, 1, Theme.outline),
                Shape.bar(5.5, 23, 2, 9, 0.5, metal.shaded(0.6)),
                Shape.bar(-12, 35, 24, 2, 0.5, metal.shaded(0.75))
            ]
        case .goggles:
            var parts: [SKNode] = [Shape.bar(-12, 35, 23, 12, 8, Theme.trunk), Shape.bar(-12, 35, 23, 3.5, 1, Theme.trunk.shaded(0.7))]
            for x: CGFloat in [1, 8] {
                parts.append(Shape.oval(8, 8, metal, x, 38))
                parts.append(Shape.oval(5, 5, Theme.gemDark, x, 38))
            }
            return parts
        case .veil:
            return [
                Shape.poly([(2, 44), (-9, 42), (-14, 34), (-14, 17), (-6, 19), (-4, 36), (9, 38), (9, 42)], body),
                Shape.stroke([(-10, 38), (-11, 20)], body.shaded(0.75), 1.2),
                Shape.poly([(4.5, 43), (8, 39.5), (4.5, 36), (1, 39.5)], Theme.positive.shaded(0.75))
            ]
        case .crown:
            return [
                Shape.poly([(8, 36), (4, 43), (14, 46), (18, 58), (21, 45)], bone, mirror: -1),
                Shape.poly([(8, 36), (4, 43), (14, 46), (18, 58), (21, 45)], bone),
                Shape.bar(-11, 37, 22, 5, 1, metal.shaded(0.6)),
                Shape.poly([(-10, 41), (-11, 48), (-5, 44), (0, 51), (5, 44), (11, 48), (10, 41)], Theme.coinDark),
                Shape.oval(4, 4, Theme.danger, 0, 43)
            ]
        case .horns:
            return [
                Shape.poly([(9, 35), (4, 41), (12, 43), (15, 51), (17, 41)], bone, mirror: -1),
                Shape.poly([(9, 35), (4, 41), (12, 43), (15, 51), (17, 41)], bone),
                Shape.bar(-11, 36, 22, 9, 7, metal.shaded(0.62)),
                Shape.bar(-11, 35.5, 22, 2.6, 1, metal.shaded(0.45))
            ]
        case .spikes:
            // A ragged hood with a scarf over the mouth.
            return [
                Shape.poly([(-12, 24), (-12, 40), (-6, 48), (7, 46), (12, 39), (11, 33), (2, 35), (-5, 30), (-5, 23)], body.shaded(0.75)),
                Shape.bar(-6, 24, 17, 7, 2, body.shaded(0.95))
            ]
        }
    }
}
