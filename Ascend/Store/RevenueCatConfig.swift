import Foundation

/// RevenueCat configuration. Fill these in from your RevenueCat dashboard.
enum RCConfig {
    /// Production public SDK key (App Store) from RevenueCat → Project settings →
    /// API keys. Safe to ship (it's the public key). Talks to your real App Store
    /// Connect products via the connected App.
    static let apiKey = "appl_yEscTQKkddbXoQQgqNEUedIzMSo"

    /// Entitlement identifier (`pro`). The gate unlocks on ANY active entitlement,
    /// so this is informational — keep it in sync with your RevenueCat entitlement.
    static let entitlementID = "pro"
}
