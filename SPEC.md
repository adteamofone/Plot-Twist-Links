# Plot Twist – Clickable Screenshots: Spec

Decided with Charles, 2026-12-16. This is the resurrection of Clickable
Screenshots, which died because the app couldn't identify a link's real
target when the link was pretty/shortened. The fix: capture the target
from the browser at save time, where it's already resolved.

## Product

- **Name:** Plot Twist – Clickable Screenshots (brand + SEO keywords).
- **Core loop:** In Safari, tap the extension → page screenshot + exact
  resolved target URL are stored together → in the app, the screenshot
  is a card that opens the real destination forever.
- **Library:** searchable (title / domain / URL), filterable (all,
  favorites, by domain), sortable (newest / oldest / title). Detail view
  with full screenshot, exact URL, open / copy / share / favorite / delete.
- **Capture paths:**
  1. **Safari Web Extension** (primary) — reads `location.href` (or a
     same-host canonical URL), page title, og:image from the live DOM;
     best-effort visible-tab screenshot; native handler writes to the
     shared App Group library.
  2. **Share Extension** — accepts a shared URL (+ image, + text
     containing a URL) from any app.
  3. **Manual add** — paste a URL in the app.

## Monetization (Charles's numbers, exact)

- Free: first **5** saved screenshots, full feature set.
- Attempting to store a **6th** triggers the paywall in the app.
  Extensions refuse the save at the limit and direct the user to the app
  (extensions can't present the app's paywall).
- **Plot Twist Pro** (one subscription group, unlimited saves):
  - $0.99/week — `com.plottwist.app.pro.weekly`
  - $2.99/month — `com.plottwist.app.pro.monthly`
  - $23.99/year — `com.plottwist.app.pro.yearly` (pre-selected, "Save 33%"
    badge vs monthly, computed live from StoreKit prices)
- Paywall has a full-size **"Not Now"** button that dismisses back to the
  app, plus Restore / Terms / Privacy and plain auto-renew terms.
  Weekly-subscription paywalls get hard App Review scrutiny; the clear
  pricing + easy exit is deliberate.
- No lifetime tier (unlike Duezy) — subscriptions only, per Charles.

## Architecture decisions

- **Shared storage:** App Group `group.com.plottwist.app`, file-based:
  `Library/index.json` + `Library/Images/<uuid>.jpg`. Chosen over
  SwiftData because three processes (app + 2 extensions) read/write it
  and JSON+files has no schema/migration risk. Atomic writes.
- **Entitlement mirror:** the app writes its StoreKit `isPro` into App
  Group defaults; extensions read it to enforce the gate without running
  StoreKit.
- **Canonical URL:** the content script prefers a same-host
  `rel=canonical` (strips tracking params) but never a cross-host one —
  the stored target must be the page the user is actually looking at.
- **Screenshot capture is best-effort:** `tabs.captureVisibleTab`
  support varies by Safari version. Fallback chain: visible-tab capture
  → og:image preview → link-only card. The URL is the product; the
  image is the wrapper.

## Known limitations (honest list)

- Extension works **only in Safari** (iOS platform rule). Other apps go
  through the Share Extension, where a shared shortener stays a
  shortener — only Safari capture resolves targets.
- No iCloud sync in v1; library lives on-device in the App Group
  container. (CloudKit is a v2 candidate; note Duezy's lesson — schema
  must be deployed to Production before release.)
- Link-level capture ("save this link's target" from a page you're
  reading, via context menu) is **v2**; v1 captures the current page.
- **Nothing has compiled.** No Mac in the loop; first Codemagic build is
  the first real signal. Expect a fix-up round on build #1, especially
  around extension signing/entitlements.

## Identifiers (must match App Store Connect exactly)

| Thing | ID |
|---|---|
| App bundle ID | `com.plottwist.app` |
| Safari extension | `com.plottwist.app.safari-extension` |
| Share extension | `com.plottwist.app.share-extension` |
| App Group | `group.com.plottwist.app` |
| Weekly | `com.plottwist.app.pro.weekly` |
| Monthly | `com.plottwist.app.pro.monthly` |
| Yearly | `com.plottwist.app.pro.yearly` |
