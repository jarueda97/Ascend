# RevenueCat Paywall — Content + Integration
For the "Ascend Regrowth" Paywalls v2 template. Two parts: (A) what to paste into the RevenueCat
dashboard editor to replace the placeholder content, and (B) how to wire it into the app.

═══════════════════════════════════════════════
## A) PAYWALL CONTENT — replace every placeholder
═══════════════════════════════════════════════

### Header
- **Title:** `Ascend: The Regrowth`  (or keep `Ascend Regrowth`)
- **Subtitle:** `The full campaign — every sector, every class, and a camera that won't let you cheat.`
- **Active/selected badge text:** `ACTIVE: BEST VALUE YEARLY` → keep, or `BEST VALUE` (auto-shows when annual is selected)

### Feature cards (the two image tiles) — swap the stock Apple screenshots
Images are staged in `marketing/paywall/`:

| Card | Image to upload | Title | Subtitle |
|---|---|---|---|
| 1 | `card-camera.png` | `The camera is the referee` | `No cheat reps. On-device AI counts every squat, push-up and plank.` |
| 2 | `card-map.png` | `A campaign, not a checklist` | `Clear daily levels on a living map and rebuild a fallen city.` |

### Offer block ("Pro Access" bullets) — ⚠️ current bullets describe features the app doesn't have
Replace the placeholder bullets (drop "Recovery and readiness insights" — Ascend has no such feature; misleading metadata risks a 2.3.1 rejection). Use these, which are all true to the app:

- `No-cheat rep counting — squats, push-ups & planks`
- `The full campaign — every sector and boss raid`
- `Daily streaks & XP that rebuild the city`
- `All four survivor classes`
- `New sectors added over time`

- **Plan name:** `Pro Access`
- **CTA button:** `Start Ascending`  (keep — it's good)
- **Footer links:** `Restore Purchases` · `Terms` · `Privacy`
  - **Privacy URL:** `https://ascend-regrowth.vercel.app/#privacy`
  - **Terms URL:** `https://ascend-regrowth.vercel.app/#terms`  *(needs a Terms section — see note below)*, or use Apple's standard EULA: `https://www.apple.com/legal/internet-services/itunes/dev/stdeula/`

### ✅ Pricing & plans — DECIDED
- **Annual: $49.99/year** (unchanged — no edits needed to `Configuration.storekit` or `SUBSCRIPTIONS_SETUP.md`). Ignore the template's $69.99 default; the paywall auto-shows the real product price once wired to ASC.
- **Discount badge:** replace the placeholder "19% OFF" with the real number. Annual $49.99 vs monthly $9.99×12 = $119.88 → **`SAVE 58%`**.
- **Keep all 3 plans** (weekly $6.99 / monthly $9.99 / annual $49.99). The screenshotted template shows only one plan — you must switch it to a **multi-package template** (or add a **Package list / selector** component) so weekly + monthly are selectable, with **annual pre-selected** as best value.

═══════════════════════════════════════════════
## B) APP INTEGRATION — RevenueCat SDK + remote paywall
═══════════════════════════════════════════════

This **replaces** the custom `PaywallView.swift` + `StoreManager.swift` StoreKit path with RevenueCat.

### 1. Dashboard setup (do first)
1. Create a RevenueCat project → add your App (bundle `com.chidorilabs.ascend`) → paste the **App Store Connect API key** (RevenueCat needs it to read your products) + your **App-Specific Shared Secret**.
2. Create an **Entitlement**: id `campaign` (this is what "the user is subscribed" maps to).
3. Create **Products** in RevenueCat matching your ASC product IDs:
   `com.chidorilabs.ascend.weekly` · `.monthly` · `.annual`
4. Create an **Offering** (id `default`) with **3 Packages** → Weekly, Monthly, Annual → attach each product to the `campaign` entitlement. Mark **Annual** as the default/best-value package.
5. Build/assign the **Paywall** to the `default` Offering. **Use a multi-package template** (or add a Package selector component) so all three plans show, annual pre-selected — the single-plan template you screenshotted won't surface weekly/monthly.
6. Copy the **public SDK API key** (`appl_…`).

### 2. Add the SDK
Xcode → Add Package → `https://github.com/RevenueCat/purchases-ios` → add **both** products: `RevenueCat` and `RevenueCatUI`.

### 3. Configure at launch (AscendApp / App init)
```swift
import RevenueCat
// in App init or .onAppear of the root
Purchases.logLevel = .info
Purchases.configure(withAPIKey: "appl_XXXXXXXXXXXX")   // public SDK key
```

### 4. Gate on the entitlement (replaces StoreManager.isSubscribed)
```swift
// A thin observable replacement for StoreManager
@MainActor final class Entitlements: ObservableObject {
    @Published var isSubscribed = false
    func refresh() async {
        let info = try? await Purchases.shared.customerInfo()
        isSubscribed = info?.entitlements["campaign"]?.isActive == true
    }
}
```

### 5. Present the RevenueCat paywall (replaces PaywallView)
```swift
import RevenueCatUI
import RevenueCat

// In RootView.gated, where you currently show PaywallView:
} else if !entitlements.isSubscribed {
    PaywallView(displayCloseButton: false)          // RevenueCatUI — renders your dashboard paywall
        .onPurchaseCompleted { _ in Task { await entitlements.refresh() } }
        .onRestoreCompleted  { _ in Task { await entitlements.refresh() } }
}
```
> Note: RevenueCat's `PaywallView` is a different type from your current one — delete or rename the old `PaywallView.swift` to avoid a name clash (e.g. keep it as `LegacyPaywallView` or remove it).

### 6. Keep your beta bypass
Your `AppEnv.isBeta` + "CONTINUE (BETA)" escape hatch still works — just have that button set a local override that short-circuits the gate (RevenueCat paywalls don't have a built-in bypass). Easiest: keep an `@AppStorage("betaUnlock")` flag OR'd into `isSubscribed`.

### 7. StoreKit testing
RevenueCat honors your local `Configuration.storekit` in the simulator, so you can still test purchases without sandbox.

═══════════════════════════════════════════════
## C) THINGS THIS CHANGES ELSEWHERE
═══════════════════════════════════════════════
- **App Privacy label:** flip from **"Data Not Collected"** → **"Data Not Linked to You"** with **Purchases** + **Identifiers** (Device ID) + **Usage Data**. RevenueCat is a third-party SDK that collects this. Update the App Privacy section before submitting. (Everything else — camera on-device only, no account — is unchanged.)
- **New build required** → this is a **v1.1** change, or you pause 1.0 and re-cut. It does **not** help the current stuck upload.
- **Subscriptions in ASC** are still created exactly as in `SUBSCRIPTIONS_SETUP.md` — RevenueCat sits on top of them, it doesn't replace them.
- **Terms URL:** the paywall footer needs a Terms link. I can add a `#terms` section to the existing Vercel page (EULA-style), or you point it at Apple's standard EULA.
