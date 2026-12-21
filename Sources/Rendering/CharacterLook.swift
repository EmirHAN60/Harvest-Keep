import SpriteKit

/// Describes how a character is drawn. Add a case or change colors to reskin the cast.
struct CharacterLook {
    enum Headgear: String { case strawHat, helmet, hood, plume, horns, spikes }
    enum Weapon: String { case sickle, fork, bow, sword, club, dagger }

    let name: String
    let body: UIColor
    let skin: UIColor
    let headgear: Headgear
    let weapon: Weapon
    let scale: CGFloat

    static let hero = CharacterLook(name: "hero", body: UIColor(hex: 0x2A9D8F), skin: Theme.skin,
                                    headgear: .strawHat, weapon: .sickle, scale: 1.15)

    static func unit(_ kind: UnitKind) -> CharacterLook {
        switch kind {
        case .militia:
            return CharacterLook(name: kind.rawValue, body: UIColor(hex: 0x4A6FD8), skin: Theme.skin,
                                 headgear: .helmet, weapon: .fork, scale: 0.95)
        case .archer:
            return CharacterLook(name: kind.rawValue, body: UIColor(hex: 0x3F9B5A), skin: Theme.skin,
                                 headgear: .hood, weapon: .bow, scale: 0.92)
        case .guardian:
            return CharacterLook(name: kind.rawValue, body: UIColor(hex: 0x8D99AE), skin: Theme.skin,
                                 headgear: .plume, weapon: .sword, scale: 1.3)
        }
    }

    static func enemy(_ kind: EnemyKind) -> CharacterLook {
        switch kind {
        case .raider:
            return CharacterLook(name: kind.rawValue, body: UIColor(hex: 0x7B2D8B), skin: UIColor(hex: 0xC583D6),
                                 headgear: .horns, weapon: .club, scale: 0.95)
        case .runner:
            return CharacterLook(name: kind.rawValue, body: UIColor(hex: 0xD1495B), skin: UIColor(hex: 0xFF9B85),
                                 headgear: .spikes, weapon: .dagger, scale: 0.78)
        case .brute:
            return CharacterLook(name: kind.rawValue, body: UIColor(hex: 0x5A1E3C), skin: UIColor(hex: 0xB0476B),
                                 headgear: .horns, weapon: .club, scale: 1.65)
        }
    }

    static func fighter(_ kind: FighterKind) -> CharacterLook {
        switch kind {
        case .unit(let unit): return .unit(unit)
        case .enemy(let enemy): return .enemy(enemy)
        }
    }
}

@MainActor
extension CharacterLook {
    func drawTorso() -> SKNode {
        let isEnemy = headgear == .horns || headgear == .spikes
        var parts: [SKNode] = [
            Shape.roundedRect(CGRect(x: -9, y: 7, width: 18, height: 19), radius: 7, fill: body),
            Shape.roundedRect(CGRect(x: -9, y: 7, width: 7, height: 19), radius: 3.5, fill: body.shaded(0.82)),
            Shape.ellipse(width: 21, height: 20, fill: skin, at: CGPoint(x: 0, y: 32))
        ]
        // Eyes sit towards +x because every character is drawn facing right.
        let eye: UIColor = isEnemy ? UIColor(hex: 0xFFF275) : UIColor(hex: 0x2B2D42)
        parts.append(Shape.ellipse(width: 3.4, height: 4.6, fill: eye, at: CGPoint(x: 2, y: 32)))
        parts.append(Shape.ellipse(width: 3.4, height: 4.6, fill: eye, at: CGPoint(x: 8, y: 32)))
        parts += drawHeadgear()
        return Shape.group(parts)
    }

    func drawLeg() -> SKNode {
        Shape.roundedRect(CGRect(x: -3, y: -9, width: 6.5, height: 11), radius: 3, fill: Theme.pants)
    }

    func drawWeapon() -> SKNode {
        switch weapon {
        case .sickle:
            let blade = CGMutablePath()
            blade.addArc(center: CGPoint(x: 6, y: 13), radius: 9, startAngle: .pi * 0.9, endAngle: -.pi * 0.35, clockwise: true)
            blade.addQuadCurve(to: CGPoint(x: -2.5, y: 15), control: CGPoint(x: 7, y: 21))
            blade.closeSubpath()
            let shape = SKShapeNode(path: blade)
            shape.fillColor = Theme.steel
            shape.strokeColor = .clear
            shape.lineWidth = 0
            return Shape.group([Shape.line([.zero, CGPoint(x: -2, y: 14)], color: Theme.wood, width: 3.5), shape])
        case .fork:
            return Shape.group([
                Shape.line([CGPoint(x: 0, y: -10), CGPoint(x: 0, y: 22)], color: Theme.wood, width: 3),
                Shape.line([CGPoint(x: -5, y: 30), CGPoint(x: -5, y: 22), CGPoint(x: 5, y: 22), CGPoint(x: 5, y: 30)], color: Theme.steel, width: 2.5),
                Shape.line([CGPoint(x: 0, y: 22), CGPoint(x: 0, y: 31)], color: Theme.steel, width: 2.5)
            ])
        case .bow:
            let arc = CGMutablePath()
            arc.addArc(center: CGPoint(x: -6, y: 2), radius: 14, startAngle: -1.1, endAngle: 1.1, clockwise: false)
            let shape = SKShapeNode(path: arc)
            shape.strokeColor = Theme.wood
            shape.fillColor = .clear
            shape.lineWidth = 3
            return Shape.group([
                Shape.line([CGPoint(x: 0.4, y: -10.5), CGPoint(x: 0.4, y: 14.5)], color: .white, width: 1),
                shape
            ])
        case .sword:
            return Shape.group([
                Shape.polygon([CGPoint(x: -2.5, y: 4), CGPoint(x: 2.5, y: 4), CGPoint(x: 2.5, y: 24), CGPoint(x: 0, y: 29), CGPoint(x: -2.5, y: 24)], fill: Theme.steel),
                Shape.line([CGPoint(x: -5, y: 4), CGPoint(x: 5, y: 4)], color: Theme.coin, width: 3)
            ])
        case .club:
            return Shape.polygon([CGPoint(x: -2, y: -4), CGPoint(x: 2, y: -4), CGPoint(x: 5, y: 17), CGPoint(x: 0, y: 21), CGPoint(x: -5, y: 17)], fill: Theme.wood)
        case .dagger:
            return Shape.polygon([CGPoint(x: -2, y: 0), CGPoint(x: 2, y: 0), CGPoint(x: 0, y: 14)], fill: Theme.steel)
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
            return [Shape.roundedRect(CGRect(x: -11, y: 36, width: 22, height: 10), radius: 5, fill: Theme.steel)]
        case .hood:
            return [Shape.polygon([CGPoint(x: -12, y: 30), CGPoint(x: -10, y: 42), CGPoint(x: -4, y: 49), CGPoint(x: 10, y: 42), CGPoint(x: 11, y: 37), CGPoint(x: -3, y: 37)], fill: body.shaded(0.8))]
        case .plume:
            return [
                Shape.ellipse(width: 8, height: 16, fill: Theme.roof, at: CGPoint(x: -5, y: 48)),
                Shape.roundedRect(CGRect(x: -12, y: 35, width: 24, height: 11), radius: 5, fill: Theme.steel),
                Shape.roundedRect(CGRect(x: 6, y: 8, width: 11, height: 17), radius: 4, fill: Theme.roof, stroke: Theme.steel, lineWidth: 2)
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
