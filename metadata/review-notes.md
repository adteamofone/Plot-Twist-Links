# Plot Twist — App Store Review Notes

Paste into App Store Connect → App Review Information → Notes at
submission. No demo account is needed — there are no accounts in the app.

## What the app does
Plot Twist saves screenshots that stay clickable. A companion Safari Web
Extension reads the exact resolved target URL from the page at capture
time (past pretty links, shorteners, and redirect chains) and stores it
with the screenshot in an on-device library, so the saved card opens the
real destination later. A Share Extension accepts shared URLs/images
from other apps, and URLs can also be added manually in the app.
Everything is stored locally; there is no server, no sign-up, and no
data collection (see the privacy label: Data Not Collected).

## Reviewer walkthrough (3 minutes)
1. Launch the app once (creates the library). It starts empty — that is
   expected.
2. Enable the extension: Settings → Safari → Extensions → **Plot Twist**
   → Allow.
3. In Safari, open any page → puzzle-piece icon → Plot Twist → **Save
   Clickable Screenshot**. For the clearest demo, follow a shortened
   link first, then save: the stored URL is the resolved destination,
   not the shortener.
4. Back in the app, the saved card appears in the library. Tap it, then
   **Open Link** — it opens the exact saved destination. Copy / share /
   favorite / delete are on the same detail screen.
5. Optional: in another app, Share a URL → Plot Twist, and it lands in
   the same library. Note: a shortener shared this way stays shortened —
   only Safari capture resolves targets (iOS platform limitation, stated
   in the listing).

## How to reach the paywall
The free tier allows **5 saved screenshots**. To trigger the gate: save
5 items, then try to save a 6th in the app — the Plot Twist Pro paywall
appears, with a full-size **"Not Now"** button that dismisses back to
the app. (In the extensions, the 6th save is refused with a message
directing the user to the app, because extensions cannot present the
paywall.)

## Sandbox purchase path
Products (must exist in App Store Connect with these exact IDs, all in
the "Plot Twist Pro" subscription group):
- `com.plottwist.app.pro.weekly` — $0.99/week, auto-renewing
- `com.plottwist.app.pro.monthly` — $2.99/month, auto-renewing
- `com.plottwist.app.pro.yearly` — $23.99/year, auto-renewing
  (pre-selected on the paywall)
Use any sandbox tester account: open the paywall → choose a plan →
confirm. Entitlement (unlimited saves) unlocks immediately; "Restore
Purchases," Terms, and Privacy links are on the paywall, along with
plain auto-renew terms.

## Known placeholders — stated plainly
**The app is not submittable in this exact state, and we know it.**
The Terms / Privacy links inside the paywall point to `TODO-DOMAIN`
marker URLs (`plottwist.example`) because the domain
(plottwistlinks.com) registration is not yet confirmed. Before this
build is submitted we will: confirm/register the domain, publish the
drafted privacy / terms / support pages (drafts are ready in
`website/`), fill in the support email and effective dates, and replace
the markers with the real URLs. The markers exist deliberately so the
app can never silently ship pointing at a domain we don't own.
