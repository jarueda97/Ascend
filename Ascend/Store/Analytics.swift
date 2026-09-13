import Foundation
import RevenueCat

/// Product analytics for Ascend over the ActivationPal SDK (`ActivationPal.swift`,
/// vendored verbatim from activationpal.com/sdk; one file, no dependencies).
///
/// The only file that knows the provider. Views and the game state call the
/// helpers below; the fixed funnel names the dashboard matches on
/// (`onboarding_step`, `onboarding_completed`, `paywall_shown`,
/// `paywall_plan_selected`, `paywall_purchased`, `paywall_dismissed`) go
/// through the SDK helpers or reproduce their shape. Everything else is a
/// snake_case custom event with low-cardinality props.
///
/// **RevenueCat join.** `configure` passes `Purchases.shared.appUserID`, so the
/// `rc_*` events RevenueCat posts to ActivationPal's webhook land on the same
/// timeline as the client events. That id is RevenueCat's anonymous app user
/// id, not an Apple ID or anything the person typed.
///
/// **What leaves the device, exhaustively:** the event name; its props
/// (onboarding step id and index, the goal / level / pains / class / days
/// chosen, permission outcomes, paywall plan and placement, level day, reps,
/// boss flag, streak, endless score); the RevenueCat app user id; and the
/// SDK's context: app version and build, OS version, device model, locale,
/// timezone, App Store storefront, a random per-session id and a random
/// per-install `device_id` kept in `UserDefaults.standard`.
///
/// **What never leaves:** camera frames, pose data, the horde-board alias, or
/// anything typed. Pose detection stays on device as the onboarding promises.
///
/// Declared in `PrivacyInfo.xcprivacy` and mirrored in App Store Connect as
/// Usage Data → Product Interaction and Identifiers → Device ID + User ID,
/// not linked, no tracking. ascend-regrowth.vercel.app/#privacy says the same.
enum Analytics {

    /// ActivationPal slug and publishable ingest key. `ap_pk_` can only append
    /// events to this app; the read-only `ap_sk_` agent key never goes in source.
    private static let app = "ascend"
    private static let key = "ap_pk_14360501eeb128c84b58e60ed268495c9aa41852dcbda60f"

    /// Call once from `AscendApp.init()`, after `Purchases.configure`, so the
    /// RevenueCat app user id is available. Thread-safe, non-blocking, no-op on
    /// failure; also sends `first_open`, `app_open` and the Apple Search Ads
    /// token on its own.
    static func configure() {
        #if DEBUG
        // The `-onboarding`, `-paywall`, `-screen` … launch arguments stage
        // screens for screenshots and testing, and `xcodebuild test` runs this
        // init in the test host. None of that is product use.
        if CommandLine.arguments.count > 1
            || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
            return
        }
        #endif
        ActivationPal.configure(app: app, key: key, userId: Purchases.shared.appUserID)
    }

    // MARK: Onboarding

    /// Stable ids for the fourteen screens, in `OnboardingView.step` order.
    /// Never rename: the funnel groups by them.
    static let onboardingSteps = [
        "welcome", "goal", "level", "pains", "class", "commitment", "social_proof",
        "relate", "solution", "camera", "notifications", "processing", "calibration", "ready"
    ]

    static func onboardingStep(_ index: Int, answer: String? = nil) {
        guard onboardingSteps.indices.contains(index) else { return }
        ActivationPal.onboardingStep(index, id: onboardingSteps[index], answer: answer)
    }

    static func onboardingCompleted() {
        ActivationPal.onboardingCompleted()
    }

    // MARK: Paywall

    /// The paywall is the hard gate after the intro story. Closing it lands on a
    /// locked lobby that can reopen it, so `shown` can fire more than once per
    /// install; the dashboard counts unique installs per stage.
    static let paywallPlacement = "launch"

    static func paywallShown() {
        ActivationPal.paywallShown(paywallPlacement)
    }

    static func paywallPlanSelected(_ package: Package) {
        ActivationPal.track("paywall_plan_selected", ["plan": plan(package), "placement": paywallPlacement])
    }

    static func paywallPurchased(_ package: Package) {
        ActivationPal.track("paywall_purchased", ["plan": plan(package), "placement": paywallPlacement])
    }

    static func paywallDismissed() {
        ActivationPal.track("paywall_dismissed", ["placement": paywallPlacement])
    }

    static func paywallRestored(hadAccess: Bool) {
        ActivationPal.track("paywall_restored", ["had_access": hadAccess, "placement": paywallPlacement])
    }

    /// `annual`, `monthly`, `weekly`, … from the RevenueCat package type; falls
    /// back to the package identifier for custom packages.
    private static func plan(_ package: Package) -> String {
        switch package.packageType {
        case .annual: return "annual"
        case .sixMonth: return "six_month"
        case .threeMonth: return "three_month"
        case .twoMonth: return "two_month"
        case .monthly: return "monthly"
        case .weekly: return "weekly"
        case .lifetime: return "lifetime"
        default: return package.identifier.lowercased()
        }
    }

    // MARK: Product events

    static func track(_ name: String, _ props: [String: Any]? = nil) {
        ActivationPal.track(name, props)
    }
}
