import SwiftUI
import RevenueCat
import RevenueCatUI

/// Full-screen hard paywall backed by the RevenueCat dashboard paywall (the one
/// you designed + published). Replaces the old hand-built `LegacyPaywallView`.
/// No close button, no bypass — the only ways out are subscribe or restore.
struct RCPaywallGate: View {
    var onChange: () -> Void

    var body: some View {
        RevenueCatUI.PaywallView(displayCloseButton: false)
            .onPurchaseCompleted { _ in onChange() }
            .onRestoreCompleted { _ in onChange() }
            .ignoresSafeArea()
    }
}
