import Foundation
import StoreKit

enum StoreError: Error {
    case failedVerification
}

/// Source of truth for Plot Twist Pro entitlement.
///
/// StoreKit 2 model: `Transaction.currentEntitlements` only yields active,
/// non-refunded, non-revoked transactions, so `isPro` is simply "holds any
/// entitlement". Expired subscriptions fall off automatically — no receipt
/// parsing, no server.
///
/// Every entitlement change is mirrored into the App Group defaults so the
/// Safari/Share extensions can enforce the free-tier gate without running
/// StoreKit themselves.
@MainActor
final class StoreManager: ObservableObject {
    static let shared = StoreManager()

    @Published private(set) var products: [Product] = []
    @Published private(set) var isPro = false {
        didSet { LibraryStore.shared.isPro = isPro }
    }
    @Published private(set) var isLoadingProducts = false
    @Published private(set) var productsError: String?

    /// Paywall display order: yearly, monthly, weekly.
    var orderedProducts: [Product] {
        let order = StoreKitConfig.displayOrder
        return products.sorted {
            (order.firstIndex(of: $0.id) ?? Int.max) < (order.firstIndex(of: $1.id) ?? Int.max)
        }
    }

    private var transactionListener: Task<Void, Error>?

    private init() {
        // Picks up purchases, renewals, refunds and revocations made outside
        // this session (including on other devices).
        transactionListener = Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await transaction.finish()
                await self?.refreshEntitlements()
            }
        }
        Task { await refreshEntitlements() }
    }

    // MARK: - Products

    func loadProducts(force: Bool = false) async {
        guard force || products.isEmpty else { return }
        isLoadingProducts = true
        productsError = nil
        defer { isLoadingProducts = false }
        do {
            products = try await Product.products(for: StoreKitConfig.allProductIDs)
            if products.isEmpty {
                productsError = "No products found — they need to be created in App Store Connect first (see README)."
            }
        } catch {
            productsError = error.localizedDescription
        }
    }

    // MARK: - Purchase / restore

    @discardableResult
    func purchase(_ product: Product) async -> PurchaseOutcome {
        do {
            switch try await product.purchase() {
            case .success(let verification):
                let transaction = try verified(verification)
                await transaction.finish()
                await refreshEntitlements()
                return .purchased
            case .userCancelled:
                return .cancelled
            case .pending:
                // Ask-to-buy / parental approval — entitlement arrives later
                // via the transaction listener.
                return .pending
            @unknown default:
                return .cancelled
            }
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    // MARK: - Entitlements

    func refreshEntitlements() async {
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if StoreKitConfig.allProductIDs.contains(transaction.productID) {
                isPro = true
                return
            }
        }
        isPro = false
    }

    private func verified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value):
            return value
        case .unverified:
            throw StoreError.failedVerification
        }
    }
}

enum PurchaseOutcome {
    case purchased
    case cancelled
    case pending
    case failed(String)
}
