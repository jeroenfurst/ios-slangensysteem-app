import Foundation
import Observation
import StoreKit

/// Slangenwissel Premium: one non-consumable in-app purchase, verified on device by StoreKit 2.
/// No server, account or receipt upload. Entitlements come from `Transaction.currentEntitlements`,
/// so a reinstall or a second device unlocks again after "Restore purchase".
@MainActor
@Observable
final class PremiumStore {
    /// Must match the product created in App Store Connect (type: Non-Consumable).
    static let productID = "slangenwissel.premium"

    private(set) var isPremium = false
    private(set) var product: Product?
    private(set) var isLoading = false
    private(set) var isPurchasing = false
    var errorMessage: String?
    private let forcedPremium: Bool
    private var updates: Task<Void, Never>?

    init() {
        #if DEBUG && targetEnvironment(simulator)
        forcedPremium = ProcessInfo.processInfo.environment["SLANGENWISSEL_PREMIUM"] == "1"
        #else
        forcedPremium = false
        #endif
        isPremium = forcedPremium
        // Purchases approved later (Ask to Buy) or made on another device arrive here.
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                await self?.handle(result)
            }
        }
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            product = try await Product.products(for: [Self.productID]).first
        } catch {
            product = nil
        }
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                owned = true
            }
        }
        isPremium = owned || forcedPremium
    }

    func purchase() async {
        guard let product, !isPurchasing else { return }
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    errorMessage = NSLocalizedString("premium.error.unverified", comment: "")
                    return
                }
                await transaction.finish()
                await refreshEntitlements()
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func restore() async {
        do {
            try await AppStore.sync()
        } catch {
            errorMessage = error.localizedDescription
        }
        await refreshEntitlements()
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        await transaction.finish()
        await refreshEntitlements()
    }
}
