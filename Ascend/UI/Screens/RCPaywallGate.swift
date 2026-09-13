import SwiftUI
import RevenueCat
import RevenueCatUI

/// Full-screen hard paywall backed by the RevenueCat dashboard paywall (the one
/// you designed + published). Replaces the old hand-built `LegacyPaywallView`.
/// No close button, no bypass — the only ways out are subscribe or restore.
/// Hands the resulting `CustomerInfo` straight up so the gate can unlock from it
/// immediately (no re-fetch lag), which is what makes the purchase actually
/// unlock the app.
struct RCPaywallGate: View {
    var onChange: (CustomerInfo) -> Void

    var body: some View {
        RevenueCatUI.PaywallView(displayCloseButton: false)
            .onPurchaseCompleted { customerInfo in onChange(customerInfo) }
            .onRestoreCompleted { customerInfo in onChange(customerInfo) }
            .ignoresSafeArea()
    }
}
