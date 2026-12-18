# Plot Twist – Clickable Screenshots

iOS app that saves screenshots that stay clickable. A companion Safari
Web Extension reads the exact link target from the page at capture time
(past pretty links, shorteners, and redirect chains) and stores it with
the screenshot — so the saved card opens the real destination forever.
The original Clickable Screenshots died because it couldn't identify a
link's target after the fact; Plot Twist never has to guess.

**Status: scaffold complete, NOT compile-tested.** There is no Mac in
the loop — the first Codemagic build is the first real signal. Expect a
fix-up round on build #1, especially around extension signing.

Product decisions live in [SPEC.md](SPEC.md).

## Layout

```
plot-twist/
├── project.yml          # XcodeGen spec — app + Safari ext + Share ext
├── codemagic.yaml       # cloud build → TestFlight (no Mac required)
├── SPEC.md              # product decisions
├── README.md            # you are here
├── Shared/              # compiled into ALL THREE targets
│   ├── AppGroup.swift       # identifiers + plan limit (free = 5)
│   ├── SavedScreenshot.swift# the model (URL, title, date, image, …)
│   └── LibraryStore.swift   # App Group file store: index.json + Images/
├── PlotTwist/           # main app (SwiftUI)
│   ├── App/                 # entry point, StoreKit config
│   ├── Views/               # library grid, detail, paywall, add-link
│   └── Store/               # StoreKit 2 manager + Products.storekit
├── SafariExtension/     # Safari Web Extension
│   ├── SafariWebExtensionHandler.swift  # native side (writes library)
│   └── Resources/           # manifest.json, content.js, popup.*
└── ShareExtension/      # Share sheet extension (URL + image)
```

## Identifiers (must match App Store Connect EXACTLY)

| Thing | ID |
|---|---|
| App bundle ID | `com.plottwist.app` |
| Safari extension bundle ID | `com.plottwist.app.safari-extension` |
| Share extension bundle ID | `com.plottwist.app.share-extension` |
| App Group | `group.com.plottwist.app` |
| Weekly $0.99 | `com.plottwist.app.pro.weekly` |
| Monthly $2.99 | `com.plottwist.app.pro.monthly` |
| Yearly $23.99 | `com.plottwist.app.pro.yearly` |

## Compile check — no Developer account needed

You don't need the $99 Apple Developer enrollment to find out whether
this code compiles. The `compile-check` workflow in `codemagic.yaml`
builds the app (with both extensions embedded) for the iOS Simulator
with code signing disabled — no certificates, no provisioning
profiles, no env vars. Signing is only required to install on a real
iPhone, use TestFlight, or submit to the App Store.

**Connect and run it:**

1. Sign in at [codemagic.io](https://codemagic.io) with GitHub.
2. **Add application** → pick **adteamofone/Plot-Twist-Links** →
   when asked, choose **codemagic.yaml** as the configuration (not the
   workflow editor), so Codemagic uses the workflows in this repo.
3. Codemagic lists both workflows. Run **"Compile check (unsigned,
   no Developer account)"** — either hit **Start new build** and pick
   it manually, or just push to `main` (it triggers automatically).
   The free tier includes macOS build minutes, so this costs nothing.
4. Heads-up: pushing to `main` also triggers the TestFlight
   workflow, which **will fail** until the Developer account and the
   4 encrypted env vars exist. That's expected — ignore that red
   build (or disable that workflow in the Codemagic UI) until
   enrollment is done. The compile-check result is the one that
   matters right now.

**What the result means:**

- **Green** — every Swift file in the app, Safari extension, and
  Share extension compiles. The scaffold is sound; the remaining
  gates are enrollment, signing, and App Store Connect setup.
- **Red** — the build log names the file and line that failed. Send
  Synthi⁵one the log (or the failing step's output) and it gets
  fixed and pushed; repeat until green. A red first build is normal
  for never-compiled code and costs nothing but a few minutes.

## Your turn (human-touch steps)

1. **GitHub repo** — done 2026-12-18: **adteamofone/Plot-Twist-Links**,
   initial scaffold pushed to `main`.
2. **Apple Developer Program** — same enrollment gate as Duezy; nothing
   builds for TestFlight until that's active.
3. **App Store Connect app record** — create the app with bundle ID
   `com.plottwist.app`, name "Plot Twist – Clickable Screenshots".
   The two extension App IDs and the App Group are created automatically
   by Codemagic's `fetch-signing-files --create` on first build — if
   that fails, create them manually in the Developer portal:
   Identifiers → App Groups → `group.com.plottwist.app`, then enable
   App Groups on all three App IDs and assign the group to each.
4. **Subscription products** — in App Store Connect under the app:
   - Create subscription group **Plot Twist Pro**.
   - Add three auto-renewable subscriptions with the exact IDs above:
     weekly **$0.99**, monthly **$2.99**, yearly **$23.99**.
   - Sign the **Paid Applications** agreement (Agreements, Tax & Banking)
     or purchases won't work at all.
   - Add a **sandbox tester** (Users and Access → Sandbox Testers) to
     test buying in TestFlight without being charged.
5. **Codemagic** — add this repo; set the same 4 encrypted env vars as
   Duezy (`APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_KEY_IDENTIFIER`,
   `APP_STORE_CONNECT_PRIVATE_KEY`, `CERTIFICATE_PRIVATE_KEY`). The App
   Store Connect API key is account-wide, so Duezy's key works here too.
   Pushing to `main` triggers the TestFlight workflow.
6. **Privacy policy + terms URLs** (before App Store submission) —
   `StoreKitConfig` currently points at `plottwist.example` placeholders
   (marked `TODO-DOMAIN`). Charles picked **plottwistlinks.com**
   (2026-12-16; registration to confirm). Draft pages ready in
   `website/` (`index.html`, `privacy.html`, `terms.html`,
   `support.html`) — fill in `[SUPPORT-EMAIL]` and effective dates,
   publish them at `/`, `/privacy`, `/terms`, `/support`, then swap the
   placeholder URLs in `Configuration.swift`. App Review requires a real
   privacy policy, and subscription paywalls must link terms.
7. **Real app icon** — done: concept A (screenshot card peeling back
   to reveal an amber chain link), installed at 1024×1024 plus Safari
   extension sizes.

## Testing the capture flow (once on TestFlight)

1. Install from TestFlight, open Plot Twist once (creates the library).
2. Settings → Safari → Extensions → **Plot Twist** → Allow.
3. In Safari, open any page → puzzle-piece icon → Plot Twist →
   **Save Clickable Screenshot**. Try it on a shortened link: follow it
   first, then save — the stored URL is the resolved destination.
4. Back in the app, the card should be in the library; tap it, then
   **Open Link**.
5. Save 5 items, try a 6th — extension refuses with a message; in the
   app, tapping **+** shows the paywall with **Not Now**.

## Known limitations

- **Nothing has compiled yet.** First Codemagic build = first signal.
- Safari extension only works in Safari (iOS rule). Share Extension
  covers other apps, but a shared shortener stays shortened there.
- Visible-tab screenshot capture is best-effort
  (`tabs.captureVisibleTab` support varies); fallback is the page's
  og:image, then a link-only card. The URL always saves.
- No iCloud sync in v1 — library is on-device only.
- iOS 17+, SwiftUI, portrait iPhone-first. No server, no accounts,
  no analytics.
