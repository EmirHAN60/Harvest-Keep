import Foundation

/// Something a player buys once and keeps. None of them makes the player stronger.
enum Perk: String, CaseIterable, Codable {
    /// Turns off the ads between runs. Rewarded videos stay, because the player chooses them.
    case removeAds
    case farmerSkin
    case castleSkin

    var isSkin: Bool { self != .removeAds }
}

/// Which bought looks are worn right now.
struct Wardrobe: Equatable {
    var farmer = false
    var castle = false
}
