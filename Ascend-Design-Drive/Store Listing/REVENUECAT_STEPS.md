# RevenueCat Setup — Exact Order (Ascend: The Regrowth)

⚠️ **Order matters.** RevenueCat links bottom-up: App → Products → Entitlement → Offering → Paywall.
If you start at Offerings before Products exist, there's nothing to attach. Do these in order.

Your values (use these exactly):
- Bundle ID: `com.chidorilabs.ascend`
- Product IDs: `com.chidorilabs.ascend.weekly` · `.monthly` · `.annual`
- Prices: $6.99 / $9.99 / $49.99 (annual has a 7-day free trial)
- Entitlement id: `pro`
- Offering id: `default`

---

## STEP 1 — Connect App Store Connect  ✅ (you did this)
Project → **Apps** → your iOS app has Bundle ID `com.chidorilabs.ascend` + the **In-App Purchase Key** (`SubscriptionKey_64MSYG9TBP.p8`, Key ID `64MSYG9TBP`, your Issuer ID).
This is what lets RevenueCat read your products. Done.

**Prerequisite:** the 3 subscriptions must already exist in App Store Connect (you created them). If they're still "Missing Metadata" in ASC, finish them there first (price + localized name + review screenshot).

---

## STEP 2 — Products (import them into RevenueCat)
Left sidebar → **Product catalog → Products** → **+ New** (or **Import**).
- If RevenueCat offers to **import from App Store**, do that — it pulls all 3 automatically.
- Otherwise add each manually: paste `com.chidorilabs.ascend.weekly`, then `.monthly`, then `.annual`. Store = App Store.

You should end with **3 products** listed. If prices don't show yet, that's fine — they populate once ASC finishes review.

---

## STEP 3 — Entitlement (what "subscribed" means)
Left sidebar → **Product catalog → Entitlements** → **+ New**.
- **Identifier:** `pro`
- Click into it → **Attach products** → attach **all 3** (`weekly`, `monthly`, `annual`).

Now any of the 3 grants the `pro` entitlement. (Your app already unlocks on any active entitlement, so this just works.)

---

## STEP 4 — Offering + Packages (what the paywall pulls)
Left sidebar → **Product catalog → Offerings** → **+ New Offering**.
- **Identifier:** `default`
- Make it the **Current** offering (star / "Make current") — the app fetches the current offering.
- Inside the offering → **+ Add Package** three times:

| Package type | Product to attach |
|---|---|
| Annual  | `com.chidorilabs.ascend.annual`  |
| Monthly | `com.chidorilabs.ascend.monthly` |
| Weekly  | `com.chidorilabs.ascend.weekly`  |

Put **Annual first / as the default** (best value, preselected on the paywall).

---

## STEP 5 — Paywall (attach + publish)
Left sidebar → **Paywalls** (or the **Paywall** tab inside the `default` offering).
- Attach your designed paywall to the **`default`** offering.
- Fill content from `marketing/paywall/PAYWALL_COPY.md` + images from `marketing/paywall/feature-cards/`.
- Footer links: Terms `https://ascend-regrowth.vercel.app/#terms` · Privacy `https://ascend-regrowth.vercel.app/#privacy`
- **Publish.**

✅ Check: the paywall preview should now show 3 plans with your real prices (once ASC prices are live).

---

## STEP 6 — Get the production SDK key
Project settings (gear) → **API Keys** → the **App Store** key → starts with **`appl_`** (NOT `test_`).
Give this to Juan/Claude → it replaces the test key in the app, then a new build shows the real paywall.

---

## Common mistakes (what "doing it wrong" usually is)
- **Starting at Offerings** before Products exist → nothing to attach. (Do Products → Entitlement → Offering.)
- **Forgetting to make the offering "Current"** → the app fetches the current offering; if yours isn't current, the paywall is empty ("no paywall configured").
- **Paywall attached to a different offering** than the current one → same "no paywall" symptom.
- **Using the `test_` key** in the shipped app → paywall shows Test Store dummy products/prices.
- **Products not attached to the entitlement** → purchase succeeds but the app never unlocks.
