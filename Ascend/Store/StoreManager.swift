import StoreKit
import SwiftUI

/// StoreKit 2 wrapper: loads the subscription products, tracks entitlement, and
/// drives purchase / restore. Backs the hard paywall.
@MainActor
final class StoreManager: ObservableObject {
    static let weeklyID  = "com.chidorilabs.ascend.weekly"
    static let monthlyID = "com.chidorilabs.ascend.monthly"
    static let annualID  = "com.chidorilabs.ascend.annual"
    static let productIDs = [weeklyID, monthlyID, annualID]

    @Published private(set) var products: [Product] = []
    @Published private(set) var isSubscribed = false
    @Published private(set) var loading = false
    @Published var lastError: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = listenForTransactions()
        Task { await loadProducts(); await refreshEntitlements() }
    }

    deinit { updatesTask?.cancel() }

    func product(id: String) -> Product? { products.first { $0.id == id } }

    func loadProducts() async {
        loading = true
        defer { loading = false }
        do {
            let items = try await Product.products(for: Self.productIDs)
            products = items.sorted { $0.price < $1.price }
        } catch {
            lastError = error.localizedDescription
        }
    }

    func purchase(_ product: Product) async {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshEntitlements()
                }
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let t) = result,
                  t.revocationDate == nil,
                  Self.productIDs.contains(t.productID) else { continue }
            if let exp = t.expirationDate {
                if exp > Date() { active = true }
            } else {
                active = true
            }
        }
        isSubscribed = active
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let t) = update {
                    await t.finish()
                    await self?.refreshEntitlements()
                }
            }
        }
    }

    #if DEBUG
    /// Unlock in the simulator without a StoreKit config attached.
    func debugUnlock() { isSubscribed = true }
    #endif

    /// Beta/TestFlight escape hatch so testers aren't trapped by the hard paywall
    /// before the App Store Connect products exist. No-op consequence on the real
    /// store (gated by AppEnv.isBeta at the call site).
    func grantBetaAccess() { isSubscribed = true }
}

/// Build-environment detection.
enum AppEnv {
    /// The app was installed from TestFlight (or is running in a StoreKit sandbox).
    static var isSandbox: Bool {
        Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
    }
    /// Debug builds or TestFlight/sandbox builds — NOT a real App Store install.
    static var isBeta: Bool {
        #if DEBUG
        return true
        #else
        return isSandbox
        #endif
    }
}
