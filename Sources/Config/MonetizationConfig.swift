import Foundation

/// One gem pack in the shop. The price always comes from the App Store.
struct GemPack: Equatable {
    let productID: String
    let gems: Int
}

/// A product that is bought once and kept: no ads, a skin, or a bundle of skins.
struct UnlockProduct: Equatable {
    let productID: String
    let grants: Set<Perk>
}

/// Ad, shop and privacy addresses. Don't edit them here: they all live in `Config/Info.plist`.
struct MonetizationConfig {
    /// Empty turns interstitials off.
    let interstitialUnitID: String
    /// Empty removes the video offers.
    let rewardedUnitID: String
    /// Smallest pack first. Empty turns gem sales off.
    let gemPacks: [GemPack]
    /// In shop order. Empty removes them from the shop.
    let unlocks: [UnlockProduct]
    /// The public privacy policy. Without one the game shows the copy inside the app.
    let privacyPolicyURL: URL?

    static let current = MonetizationConfig(info: Bundle.main.infoDictionary ?? [:])

    init(info: [String: Any]) {
        let section = info["HarvestKeepMonetization"] as? [String: Any] ?? [:]
        interstitialUnitID = section["InterstitialAdUnitID"] as? String ?? ""
        rewardedUnitID = section["RewardedAdUnitID"] as? String ?? ""
        let packs = section["GemPacks"] as? [[String: Any]] ?? []
        gemPacks = packs.compactMap { pack in
            guard let productID = pack["ProductID"] as? String, let gems = pack["Gems"] as? Int, gems > 0 else { return nil }
            return GemPack(productID: productID, gems: gems)
        }
        let products = section["Unlocks"] as? [[String: Any]] ?? []
        unlocks = products.compactMap { product in
            guard let productID = product["ProductID"] as? String, let names = product["Grants"] as? [String] else { return nil }
            let grants = Set(names.compactMap(Perk.init(rawValue:)))
            return grants.isEmpty ? nil : UnlockProduct(productID: productID, grants: grants)
        }
        let address = section["PrivacyPolicyURL"] as? String ?? ""
        privacyPolicyURL = address.hasPrefix("https://") ? URL(string: address) : nil
    }
}
