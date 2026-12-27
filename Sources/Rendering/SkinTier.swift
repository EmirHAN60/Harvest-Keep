import SpriteKit

/// The look shared by one side of the battle for ten waves.
/// Tiers 0 to 4 are hand made. Later tiers reuse 1 to 4 in new colors, so the look never stops changing.
struct SkinTier {
    enum Side { case ally, enemy }

    let index: Int
    let side: Side
    /// Which hand made look is used, 0 to 4.
    let art: Int
    private let hueShift: CGFloat

    init(index: Int, side: Side) {
        self.index = index
        self.side = side
        art = index <= 4 ? max(0, index) : 1 + (index - 1) % 4
        hueShift = CGFloat(max(0, index - 1) / 4) * 0.17
    }

    var key: String { "\(side).\(index)" }

    /// Belts, collars and emblems.
    var trim: UIColor { pick(ally: [0xC2502E, 0xDCE3EC, 0xFFC93C, 0xA8F0FF, 0xFFD23F], enemy: [0x4B2354, 0x8E9AAF, 0xFF7A3D, 0xCFF4FF, 0xFF3DD8]) }
    /// Blades, helmets and shoulder plates.
    var metal: UIColor { pick(ally: [0xDCE3EC, 0xB8C4D6, 0xFFE08A, 0x9BE8FF, 0x4A4A68], enemy: [0xDCE3EC, 0x7C8798, 0x4A2A2A, 0xBFD8E8, 0x2A1B3D]) }
    var weaponGlow: UIColor? { art >= 2 ? trim : nil }
    var cape: UIColor? { art >= 2 ? pick(ally: [0, 0, 0xD1343F, 0xF4F8FF, 0x2B2440], enemy: [0, 0, 0x8C1C13, 0x5E7C99, 0x14091F]) : nil }
    var aura: UIColor? { art >= 3 ? trim : nil }
    var hasShoulders: Bool { art >= 1 }
    var hasEmblem: Bool { art >= 2 }
    var hasCrest: Bool { art >= 3 }
    var hasSpikes: Bool { art >= 4 }
    /// Each tier stands a little taller.
    var scale: CGFloat { 1 + CGFloat(art) * 0.045 }

    /// Clothes keep the unit's own color, so players can still tell units apart.
    func cloth(_ base: UIColor) -> UIColor {
        switch side {
        case .ally:
            return base.shaded([1, 0.88, 1.08, 1.2, 0.62][art]).hueShifted(hueShift)
        case .enemy:
            return pick(ally: [], enemy: [0, 0x5B6B3A, 0x7A1F1A, 0x4F7391, 0x24142F], fallback: base)
        }
    }

    func skin(_ base: UIColor) -> UIColor {
        guard side == .enemy else { return base }
        return pick(ally: [], enemy: [0, 0x8FBF5A, 0xE0563B, 0xCFE8F2, 0x6B4A8C], fallback: base)
    }

    var eyes: UIColor {
        side == .ally ? UIColor(hex: 0x2B2D42) : pick(ally: [], enemy: [0xFFF275, 0xFFE14D, 0xFFF3B0, 0x2FD9FF, 0xFF3DD8])
    }

    /// `fallback` replaces the first entry, for colors that start out different per character.
    private func pick(ally: [UInt32], enemy: [UInt32], fallback: UIColor? = nil) -> UIColor {
        if art == 0, let fallback { return fallback }
        let hex = side == .ally ? ally[art] : enemy[art]
        return UIColor(hex: hex).hueShifted(hueShift)
    }
}
