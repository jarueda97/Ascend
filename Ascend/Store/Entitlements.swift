import Foundation
import RevenueCat

/// RevenueCat-backed replacement for `StoreManager`'s entitlement tracking.
/// Publishes whether the user currently holds the `campaign` entitlement, and
/// stays live via RevenueCat's customer-info stream (so a purchase/restore/expiry
/// flips the gate without a manual poll).
@MainActor
final class RCEntitlements: ObservableObject {
    @Published private(set) var isSubscribed = false
    @Published private(set) var ready = false
    @Published private(set) var debugSummary = "fetching…"   // DEBUG on-screen diagnostic

    private var streamTask: Task<Void, Never>?

    init() {
        Task { await refresh() }
        streamTask = Task { [weak self] in
            for await info in Purchases.shared.customerInfoStream {
                self?.apply(info)
            }
        }
    }

    deinit { streamTask?.cancel() }

    func refresh() async {
        do {
            let info = try await Purchases.shared.customerInfo()
            apply(info)
        } catch {
            debugSummary = "customerInfo ERROR: \(error.localizedDescription)"
        }
        ready = true
    }

    private func apply(_ info: CustomerInfo) {
        // Unlock on any active entitlement — robust across the Test Store setup and
        // the eventual production entitlement, without hardcoding the exact id.
        isSubscribed = !info.entitlements.active.isEmpty
        let active = info.entitlements.active.keys.sorted().joined(separator: ", ")
        let all = info.entitlements.all.keys.sorted().joined(separator: ", ")
        debugSummary = "active(\(info.entitlements.active.count)): [\(active)]  ·  all: [\(all)]"
    }
}
