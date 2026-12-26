import UIKit

/// All colors and fonts. Swap these values to reskin the game without touching any logic.
enum Theme {
    static let font = "AvenirNext-Heavy"

    // Ground
    static let grass = UIColor(hex: 0x7FA259)
    static let grassPatch = UIColor(hex: 0x6E924D)
    static let lane = UIColor(hex: 0xB99A6E)
    static let laneEdge = UIColor(hex: 0x94774F)
    static let yard = UIColor(hex: 0xC9B084)
    static let soil = UIColor(hex: 0x5E4331)
    static let furrow = UIColor(hex: 0x4C3526)
    static let fence = UIColor(hex: 0x85603F)

    // Props
    static let cropRipe = UIColor(hex: 0xCE9B35)
    static let cropTip = UIColor(hex: 0xEBC562)
    static let cropYoung = UIColor(hex: 0x7A9445)
    static let bundle = UIColor(hex: 0xD8AE55)
    static let bundleBand = UIColor(hex: 0x9A4229)
    static let leaf = UIColor(hex: 0x466F3D)
    static let trunk = UIColor(hex: 0x5C4331)
    static let machine = UIColor(hex: 0x4F7772)
    static let machineAccent = UIColor(hex: 0xE2DACA)
    static let stone = UIColor(hex: 0xB3B3AE)
    static let roof = UIColor(hex: 0x3F5B9A)
    static let door = UIColor(hex: 0x55392A)
    static let rock = UIColor(hex: 0x8D8F90)
    static let water = UIColor(hex: 0x4A8FB0)
    static let flowers: [UIColor] = [0xF0ECDD, 0xE3BC49, 0xC97A83, 0x9C86BE].map { UIColor(hex: $0) }

    // Castle, one entry per upgrade level
    static let castleWalls: [UIColor] = [0x8A6442, 0xA3A5A4, 0xB2B1AA, 0xBCB8AE, 0xCFC5B0, 0xDDD3BC].map { UIColor(hex: $0) }
    static let castleRoofs: [UIColor] = [0xA98245, 0x4A6590, 0x3F5B9A, 0x97413A, 0x5E4691, 0xC4933A].map { UIColor(hex: $0) }
    static let flags: [UIColor] = [0xFFFFFF, 0x7EE081, 0x5CC8FF, 0xFF9F43, 0xB98CFF, 0xFFD23F].map { UIColor(hex: $0) }
    // The same for the frost skin from the shop
    static let frostWalls: [UIColor] = [0x7F95A8, 0x93A9BC, 0xA5BACB, 0xB6CAD9, 0xC9DBE7, 0xDCEAF3].map { UIColor(hex: $0) }
    static let frostRoofs: [UIColor] = [0x5E8C96, 0x2F7F93, 0x2B738F, 0x2A6587, 0x32558A, 0x3B4A94].map { UIColor(hex: $0) }
    static let snow = UIColor(hex: 0xF4FAFF)
    static let windowDark = UIColor(hex: 0x3A3F55)
    static let windowLit = UIColor(hex: 0xFFE28A)

    /// The thin line around characters and buildings.
    static let outline = UIColor(hex: 0x1E1B22)

    // Characters
    static let skin = UIColor(hex: 0xD9A582)
    static let pants = UIColor(hex: 0x3A3A44)
    static let potion = UIColor(hex: 0x9BE33F)
    static let steel = UIColor(hex: 0xC3C9CF)
    static let wood = UIColor(hex: 0x74502F)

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
