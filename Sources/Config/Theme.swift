import UIKit

/// All colors and fonts. Swap these values to reskin the game without touching any logic.
enum Theme {
    static let font = "AvenirNext-Heavy"

    // Ground
    static let grass = UIColor(hex: 0x7CC576)
    static let grassPatch = UIColor(hex: 0x6DB868)
    static let lane = UIColor(hex: 0xD9B98A)
    static let laneEdge = UIColor(hex: 0xC4A273)
    static let yard = UIColor(hex: 0xEBD3A4)
    static let soil = UIColor(hex: 0x7A5138)
    static let furrow = UIColor(hex: 0x6A442E)
    static let fence = UIColor(hex: 0xB9784F)

    // Props
    static let cropRipe = UIColor(hex: 0xF2B632)
    static let cropTip = UIColor(hex: 0xFFD968)
    static let cropYoung = UIColor(hex: 0x7FB347)
    static let bundle = UIColor(hex: 0xF0C766)
    static let bundleBand = UIColor(hex: 0xC2502E)
    static let leaf = UIColor(hex: 0x3F9B5A)
    static let trunk = UIColor(hex: 0x7B4F35)
    static let machine = UIColor(hex: 0x2FA7A0)
    static let machineAccent = UIColor(hex: 0xF5F1E6)
    static let stone = UIColor(hex: 0xC9CED8)
    static let roof = UIColor(hex: 0x4A6FD8)
    static let door = UIColor(hex: 0x6B4630)
    static let rock = UIColor(hex: 0x9AA3B2)
    static let water = UIColor(hex: 0x4FB3E8)
    static let flowers: [UIColor] = [0xFFFFFF, 0xFFD23F, 0xFF8FA3, 0xB98CFF].map { UIColor(hex: $0) }

    // Castle, one entry per upgrade level
    static let castleWalls: [UIColor] = [0xB07B4F, 0xB9BFCA, 0xC9CED8, 0xD3D3DE, 0xE9E3D6, 0xF4EEDF].map { UIColor(hex: $0) }
    static let castleRoofs: [UIColor] = [0xD9A441, 0x5C84C9, 0x4A6FD8, 0xC2483F, 0x7A4FC9, 0xF0B429].map { UIColor(hex: $0) }
    static let flags: [UIColor] = [0xFFFFFF, 0x7EE081, 0x5CC8FF, 0xFF9F43, 0xB98CFF, 0xFFD23F].map { UIColor(hex: $0) }
    static let windowDark = UIColor(hex: 0x3A3F55)
    static let windowLit = UIColor(hex: 0xFFE28A)

    // Characters
    static let skin = UIColor(hex: 0xF3C39A)
    static let pants = UIColor(hex: 0x3C4257)
    static let potion = UIColor(hex: 0x9BE33F)
    static let steel = UIColor(hex: 0xDCE3EC)
    static let wood = UIColor(hex: 0x8C5A3A)

    // Interface
    static let panel = UIColor(hex: 0x232946)
    static let tray = UIColor(hex: 0x141937, alpha: 0.82)
    static let panelLight = UIColor(hex: 0x3A4270)
    static let text = UIColor.white
    static let textDim = UIColor(hex: 0xB8C1EC)
    static let coin = UIColor(hex: 0xFFC93C)
    static let coinDark = UIColor(hex: 0xD99A1C)
    static let positive = UIColor(hex: 0x4CD07D)
    static let warning = UIColor(hex: 0xFF9F43)
    static let danger = UIColor(hex: 0xF25F5C)
    static let guide = UIColor(hex: 0x33B5FF)
    static let shadow = UIColor(hex: 0x000000, alpha: 0.22)
    static let gem = UIColor(hex: 0x36D6C3)
    static let gemLight = UIColor(hex: 0xA8FFF1)
    static let gemDark = UIColor(hex: 0x178F8A)

    // Rainy evenings
    static let night = UIColor(hex: 0x141B4D)
    static let rain = UIColor(hex: 0xCFE3FF)
    static let puddle = UIColor(hex: 0x8FB4F0)
    static let summon = UIColor(hex: 0xC04DFF)

    // Light over the whole world. The tint changes with every skin tier.
    static let ambience: [UIColor] = [
        UIColor(hex: 0xFFF1C9, alpha: 0.04), UIColor(hex: 0xFFB35C, alpha: 0.13), UIColor(hex: 0xFF6F61, alpha: 0.14),
        UIColor(hex: 0x4F7BFF, alpha: 0.17), UIColor(hex: 0x7A3FFF, alpha: 0.18)
    ]

    static func color(of skill: SkillKind) -> UIColor {
        switch skill {
        case .frost: return UIColor(hex: 0x5CC8FF)
        case .meteor: return UIColor(hex: 0xFF7A3D)
        case .rage: return UIColor(hex: 0xF25F5C)
        case .goldRush: return coin
        case .shield: return UIColor(hex: 0xB98CFF)
        }
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    /// Moves the color around the color wheel. 1 is a full turn.
    func hueShifted(_ amount: CGFloat) -> UIColor {
        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        guard getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha) else { return self }
        let turned = (hue + amount).truncatingRemainder(dividingBy: 1)
        return UIColor(hue: turned, saturation: saturation, brightness: brightness, alpha: alpha)
    }

    /// Multiplies brightness: below 1 darkens, above 1 lightens.
    func shaded(_ factor: CGFloat) -> UIColor {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return UIColor(red: min(red * factor, 1), green: min(green * factor, 1), blue: min(blue * factor, 1), alpha: alpha)
    }
}
