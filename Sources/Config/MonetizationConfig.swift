import Foundation

/// One gem pack in the shop. The price always comes from the App Store.
struct GemPack: Equatable {
    let productID: String
    let gems: Int
}

/// Ad and shop identifiers. Don't edit them here: they all live in `Config/Info.plist`.
struct MonetizationConfig {
    /// Empty turns interstitials off.
    let interstitialUnitID: String
    /// Empty removes the video offer from the last stand.
    let rewardedUnitID: String
    /// Smallest pack first. Empty turns purchases off.
    let gemPacks: [GemPack]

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
    }
}
