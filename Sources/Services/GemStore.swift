import OSLog
import StoreKit
import UIKit

/// Sells gem packs with StoreKit 2. Without a connection the shop simply has no prices.
@MainActor
final class GemStore {
    enum Status { case loading, ready, unavailable }
    enum Outcome { case purchased, pending, cancelled, failed }

    struct Offer {
        let pack: GemPack
        /// Localized by the App Store, for example "₺399,99". Nil until products load.
        let price: String?
        /// Extra gems per unit of money compared with the smallest pack, for example 25.
        let bonusPercent: Int
    }

    private(set) var status = Status.loading
    /// Called after prices load, or after gems arrive in the background.
    var onChange: (() -> Void)?

    private let packs: [GemPack]
    private let profile: PlayerProfile
    private var products: [String: Product] = [:]
    private var updates: Task<Void, Never>?
    private var isLoading = false
    private let log = Logger(subsystem: "HarvestKeep", category: "store")

    init(packs: [GemPack], profile: PlayerProfile) {
        self.packs = packs
        self.profile = profile
    }

    deinit { updates?.cancel() }

    func start() {
        guard updates == nil else { return }
        // Delivers purchases that were approved later, interrupted by a crash, or refunded.
        updates = Task { [weak self] in
            for await result in Transaction.unfinished { await self?.settle(result) }
            for await result in Transaction.updates { await self?.settle(result) }
        }
        loadProducts()
    }

    /// Safe to call often. Retries after an earlier failure.
    func loadProducts() {
        guard !isLoading, products.count < packs.count || packs.isEmpty else { return }
        isLoading = true
        if products.isEmpty { status = .loading }
        Task {
            do {
                let found = try await Product.products(for: packs.map(\.productID))
                products = Dictionary(uniqueKeysWithValues: found.map { ($0.id, $0) })
                log.info("Loaded \(found.count) of \(self.packs.count) gem packs")
            } catch {
                log.error("Gem packs didn't load: \(error.localizedDescription)")
            }
            status = products.isEmpty ? .unavailable : .ready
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
            return Offer(pack: pack, price: products[pack.productID]?.displayPrice, bonusPercent: bonus)
        }
    }

    func purchase(_ productID: String, in scene: UIWindowScene) async -> Outcome {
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

    private func rate(of pack: GemPack) -> Double? {
        guard let product = products[pack.productID], product.price > 0 else { return nil }
        return Double(pack.gems) / NSDecimalNumber(decimal: product.price).doubleValue
    }

    /// Pays out one App Store transaction. Gems are saved before the transaction is finished,
    /// so a crash in between can't lose a purchase, and the saved ID stops a double payout.
    @discardableResult
    private func settle(_ result: VerificationResult<Transaction>) async -> Bool {
        guard case .verified(let transaction) = result else {
            log.error("Ignored a transaction the App Store didn't sign")
            return false
        }
        // An unknown product is left unfinished, so a later app version can still deliver it.
        guard let pack = packs.first(where: { $0.productID == transaction.productID }) else { return false }
        if transaction.revocationDate != nil {
            profile.refund(transaction: transaction.id)
        } else {
            profile.credit(pack.gems * transaction.purchasedQuantity, transaction: transaction.id)
        }
        await transaction.finish()
        onChange?()
        return true
    }
}
