# App Store Connect — Subscription Setup Walkthrough
**App:** Ascend: The Regrowth · **Bundle:** com.chidorilabs.ascend

The app already references three product IDs in code (`StoreManager.swift`). These IDs must match **exactly** in App Store Connect or purchases fail. Do not rename them.

| Plan | Product ID | Duration | Price (USD) | Free trial |
|---|---|---|---|---|
| Weekly | `com.chidorilabs.ascend.weekly` | 1 week | $6.99 | — |
| Monthly | `com.chidorilabs.ascend.monthly` | 1 month | $9.99 | — |
| Annual | `com.chidorilabs.ascend.annual` | 1 year | $49.99 | **7 days** |

---

## STEP 0 — Prerequisites (do these first, or products can't be created/sold)

1. **Paid Applications Agreement** must be **Active.**
   ASC → **Business** (or **Agreements, Tax, and Banking**) → accept the **Paid Apps** agreement.
2. **Banking** info added (where Apple pays you).
3. **Tax** forms completed (at least the U.S. W-8BEN — you're a non-US person, so W-8BEN, not W-9).

> Until the Paid Apps agreement is Active, subscriptions show as "Missing Metadata / Developer Action Needed" and the app can't be approved. This is the #1 thing that silently blocks a subscription launch.

---

## STEP 1 — Create the Subscription Group

ASC → your app → **Monetization → Subscriptions** → **Create** (Subscription Group).

- **Reference Name (internal):** `Ascend Campaign Access`
- **Group Display Name (public, localized):**
  - English: `Ascend Campaign`
  - Spanish: `Campaña Ascend`

All three plans go **inside this one group** — that makes them mutually exclusive (a user has one of them at a time) and lets users upgrade/downgrade between them.

---

## STEP 2 — Create each subscription (repeat 3×)

Inside the group → **Create Subscription** for each row in the table.

For **each** product set:
1. **Reference Name (internal):** e.g. `Ascend Weekly`, `Ascend Monthly`, `Ascend Annual`
2. **Product ID:** paste **exactly** from the table above.
3. **Subscription Duration:** 1 Week / 1 Month / 1 Year respectively.
4. **Subscription Price:** tap **Add Pricing** → pick the base country (United States) → enter the price → Apple auto-fills all other territories (review/adjust if you want round local prices).
   - Weekly → $6.99 · Monthly → $9.99 · Annual → $49.99
5. **Localized display info** (add both languages):

   | | English display name | Description |
   |---|---|---|
   | Weekly | `Weekly` | `Full campaign access, billed weekly.` |
   | Monthly | `Monthly` | `Full campaign access, billed monthly.` |
   | Annual | `Annual` | `Full campaign access, billed yearly. Best value.` |

   | | Spanish display name | Descripción |
   |---|---|---|
   | Weekly | `Semanal` | `Acceso completo a la campaña, cobro semanal.` |
   | Monthly | `Mensual` | `Acceso completo a la campaña, cobro mensual.` |
   | Annual | `Anual` | `Acceso completo a la campaña, cobro anual. Mejor valor.` |

6. **App Store Promotion / Review Information:**
   - **Review screenshot (required):** upload a screenshot of your **paywall** showing the plans. Use `marketing/appstore/` or grab a fresh one — any clear shot of the paywall works. Apple requires this per product or the product stays "Missing Metadata."
   - **Review notes:** `Subscription unlocks the full campaign after onboarding. In the review build, "CONTINUE (BETA)" on the paywall also grants access.`

---

## STEP 3 — Add the 7-day free trial (Annual only)

Open the **Annual** subscription → **Subscription Prices** section → **Introductory Offers** (or **View all Subscription Pricing → Create Introductory Offer**):

- **Type:** Free
- **Duration:** 1 week (7 days)
- **Territories:** All
- **Eligibility:** New subscribers
- **Start/End:** Start immediately, no end date

This matches what the paywall promises ("7 días gratis / 7-day free trial") and your local `Configuration.storekit`.

---

## STEP 4 — Attach products to the version & submit together

- On the app's **version page**, scroll to **In-App Purchases and Subscriptions** → **+** → add all three.
- **Submit the subscriptions in the SAME submission as the app's first version.** For the first release, IAPs must be reviewed *with* the build — you can't approve the app first and add paid subscriptions after without a new review.

---

## STEP 5 — Sanity check against the code
The IDs below are what the app queries. They must exist and be **"Ready to Submit"** (or Approved) in ASC:
```
com.chidorilabs.ascend.weekly
com.chidorilabs.ascend.monthly
com.chidorilabs.ascend.annual
```
If the paywall shows "Producto no disponible / Product not available" on a TestFlight or live build, it's almost always: (a) Paid Apps agreement not Active, (b) a product ID typo, or (c) products still in "Missing Metadata." All three are fixed in the steps above.

---

## Common rejection reasons for subscription apps (and how this listing avoids them)
- **3.1.2 — subscription terms not disclosed:** ✅ your Description already states duration, auto-renew, and cancellation; the paywall repeats it.
- **Missing privacy policy / terms functional links:** ✅ the Support/Privacy page (`marketing/site/index.html`) covers this once it's live — link it on the paywall too if you can.
- **IAP "Missing Metadata":** ✅ avoided by adding the review screenshot + localized names in Step 2.
- **Products not submitted with first build:** ✅ Step 4.
