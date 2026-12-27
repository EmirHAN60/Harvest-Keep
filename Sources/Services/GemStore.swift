import OSLog
import StoreKit
import UIKit

/// Sells gem packs and one-time unlocks with StoreKit 2. Without a connection the shop simply has no prices.
///
/// Debug builds that can't reach any product, for example when started without Xcode, use a pretend shop.
/// Release builds never hand out anything that the App Store didn't confirm.
@MainActor
final class GemStore {
    enum Status { case loading, ready, unavailable }
    enum Outcome { case purchased, pending, cancelled, failed }
    enum RestoreOutcome { case restored, nothingFound, cancelled, failed }

    struct Offer {
        let pack: GemPack
        /// Localized by the App Store, for example "₺399,99". Nil until products load.
        let price: String?
        /// Extra gems per unit of money compared with the smallest pack, for example 25.
        let bonusPercent: Int
    }

    struct UnlockOffer {
        let product: UnlockProduct
        let price: String?
        let isOwned: Bool
    }

    private(set) var status = Status.loading
    /// Called after prices load, or after a purchase arrives in the background.
    var onChange: (() -> Void)?

    private let packs: [GemPack]
    private let unlocks: [UnlockProduct]
    private let profile: PlayerProfile
    private var products: [String: Product] = [:]
    private var updates: Task<Void, Never>?
    private var isLoading = false
    private let log = Logger(subsystem: "HarvestKeep", category: "store")
    /// True while the pretend shop of Debug builds is open.
    private(set) var isPretend = false

    init(packs: [GemPack], unlocks: [UnlockProduct], profile: PlayerProfile) {
        self.packs = packs
        self.unlocks = unlocks
        self.profile = profile
    }

    deinit { updates?.cancel() }

    func start() {
        guard updates == nil else { return }
        // Delivers purchases that were approved later, interrupted by a crash, or refunded.
        updates = Task { [weak self] in
            await self?.syncUnlocks()
            for await result in Transaction.unfinished { await self?.settle(result) }
            for await result in Transaction.updates { await self?.settle(result) }
        }
        loadProducts()
    }

    /// Safe to call often. Retries after an earlier failure.
    func loadProducts() {
        let ids = packs.map(\.productID) + unlocks.map(\.productID)
        guard !isLoading, !isPretend, products.count < ids.count || ids.isEmpty else { return }
        isLoading = true
        if products.isEmpty { status = .loading }
        Task {
            do {
                let found = try await Product.products(for: ids)
                products = Dictionary(uniqueKeysWithValues: found.map { ($0.id, $0) })
                log.info("Loaded \(found.count) of \(ids.count) products")
            } catch {
                log.error("Products didn't load: \(error.localizedDescription)")
            }
            status = products.isEmpty ? .unavailable : .ready
            #if DEBUG
            if products.isEmpty {
                isPretend = true
                status = .ready
            }
            #endif
            isLoading = false
            onChange?()
        }
    }

    var offers: [Offer] {
        let baseRate = packs.first.flatMap(rate)
        return packs.map { pack in
            var bonus = 0
            if let baseRate, let rate = rate(of: pack) {
                // Rounded down to a multiple of five, so the badge never promises too much.
                bonus = max(0, Int((rate / baseRate - 1) * 100) / 5 * 5)
            }
            return Offer(pack: pack, price: price(of: pack.productID), bonusPercent: bonus)
        }
    }

    var unlockOffers: [UnlockOffer] {
        unlocks.map { product in
            UnlockOffer(product: product, price: price(of: product.productID), isOwned: product.grants.allSatisfy { profile.owns($0) })
        }
    }

    func purchase(_ productID: String, in scene: UIWindowScene) async -> Outcome {
        #if DEBUG
        if isPretend { return await pretendPurchase(productID) }
        #endif
        guard let product = products[productID] else { return .failed }
        do {
            switch try await product.purchase(confirmIn: scene) {
            case .success(let result):
                return await settle(result) ? .purchased : .failed
            case .pending:
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .failed
            }
        } catch {
            log.error("Purchase failed: \(error.localizedDescription)")
            return .failed
        }
    }

    /// Brings back Remove Ads and skins, for example on a new iPhone. Used up gems can't be restored.
    func restore() async -> RestoreOutcome {
        #if DEBUG
        if isPretend { return ownsAnything ? .restored : .nothingFound }
        #endif
        do {
            // Asks the App Store again. iOS may ask for the Apple Account password.
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            return .cancelled
        } catch {
            log.error("Restoring failed: \(error.localizedDescription)")
            return .failed
        }
        await syncUnlocks()
        return ownsAnything ? .restored : .nothingFound
    }

    private var ownsAnything: Bool { Perk.allCases.contains { profile.owns($0) } }

    private func price(of productID: String) -> String? {
        #if DEBUG
        if isPretend { return Self.pretendPrices[productID.components(separatedBy: ".").last ?? ""] ?? "$0.99" }
        #endif
        return products[productID]?.displayPrice
    }

    private func rate(of pack: GemPack) -> Double? {
        guard let product = products[pack.productID], product.price > 0 else { return nil }
        return Double(pack.gems) / NSDecimalNumber(decimal: product.price).doubleValue
    }

    /// Compares the saved unlocks with the App Store. StoreKit keeps its own copy, so this works offline too.
    /// Something is taken away only when the App Store says it was refunded, never because an answer is missing.
    private func syncUnlocks() async {
        var owned: Set<Perk> = [], refunded: Set<Perk> = []
        for unlock in unlocks {
            guard case .verified(let transaction)? = await Transaction.latest(for: unlock.productID) else { continue }
            if transaction.revocationDate == nil {
                owned.formUnion(unlock.grants)
            } else {
                refunded.formUnion(unlock.grants)
            }
        }
        // A skin that was also bought on its own survives the refund of a bundle.
        profile.revoke(refunded.subtracting(owned))
        profile.unlock(owned)
        onChange?()
    }

    /// Pays out one App Store transaction. Everything is saved before the transaction is finished,
    /// so a crash in between can't lose a purchase, and the saved ID stops a double payout of gems.
    @discardableResult
    private func settle(_ result: VerificationResult<Transaction>) async -> Bool {
        guard case .verified(let transaction) = result else {
            log.error("Ignored a transaction the App Store didn't sign")
            return false
        }
        if let pack = packs.first(where: { $0.productID == transaction.productID }) {
            if transaction.revocationDate != nil {
                profile.refund(transaction: transaction.id)
            } else {
                profile.credit(pack.gems * transaction.purchasedQuantity, transaction: transaction.id)
            }
        } else if let unlock = unlocks.first(where: { $0.productID == transaction.productID }) {
            if transaction.revocationDate != nil {
                await syncUnlocks()
            } else {
                profile.unlock(unlock.grants)
            }
        } else {
            // An unknown product is left unfinished, so a later app version can still deliver it.
            return false
        }
        await transaction.finish()
        onChange?()
        return true
    }

    #if DEBUG
    // MARK: Pretend shop

    private static let pretendPrices = [
        "handful": "$0.99", "pouch": "$4.99", "chest": "$9.99", "vault": "$14.99", "treasury": "$29.99",
        "removeads": "$3.99", "farmer": "$1.99", "castle": "$1.99", "bundle": "$2.99"
    ]

    private func pretendPurchase(_ productID: String) async -> Outcome {
        try? await Task.sleep(for: .seconds(0.6))
        if let pack = packs.first(where: { $0.productID == productID }) {
            profile.credit(pack.gems, transaction: UInt64.random(in: 1...UInt64.max))
        } else if let unlock = unlocks.first(where: { $0.productID == productID }) {
            profile.unlock(unlock.grants)
        } else {
            return .failed
        }
        return .purchased
    }
    #endif
}
