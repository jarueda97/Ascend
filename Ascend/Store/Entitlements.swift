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

    /// Apply a CustomerInfo we already hold (e.g. the one handed to us by the
    /// paywall's purchase/restore callback) so unlock is instant and doesn't wait
    /// on a re-fetch that can return stale, pre-purchase cache.
    func apply(_ info: CustomerInfo) {
        // Unlock on any active entitlement OR any active subscription. Gating on
        // entitlements alone means a successful purchase whose product isn't mapped
        // to an entitlement in the RevenueCat dashboard never unlocks the app — the
        // exact bug App Review hit (2.1(b)): "purchased … but no features unlocked".
        // activeSubscriptions reflects the StoreKit purchase directly, independent
        // of entitlement configuration, so a real purchase always unlocks.
        isSubscribed = !info.entitlements.active.isEmpty || !info.activeSubscriptions.isEmpty
        let active = info.entitlements.active.keys.sorted().joined(separator: ", ")
        let subs = info.activeSubscriptions.sorted().joined(separator: ", ")
        debugSummary = "ent(\(info.entitlements.active.count)): [\(active)]  ·  subs(\(info.activeSubscriptions.count)): [\(subs)]"
    }
}
