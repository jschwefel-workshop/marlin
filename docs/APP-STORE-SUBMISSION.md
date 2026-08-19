# Marlin — Mac App Store Submission Runbook (v1.0.0 debut)

Status of everything needed to ship Marlin on the Mac App Store, and the plan of
record for the **v1.0.0** App Store debut. Items are grouped by whether they can
be done **without** an Apple Developer account vs. what needs the account / App
Store Connect setup.

> **Two runbooks, two purposes.** This file is the **status + preparation** record —
> what is done, what each store field is, the decisions behind them. The **step-by-step
> deploy procedure** (the one you run) is `docs/app-store/SUBMIT-STEPS.md`, with its
> background in `docs/app-store/SUBMIT-NOTES.md`. When they disagree on a procedure,
> the SUBMIT-* pair wins; this file is the surrounding context.

Marlin is unusually well-prepared: the App Sandbox + security-scoped-bookmark
foundation (the part that usually requires the most rework) is already correct.

## v1.0.0 plan

- **Fresh app at 1.0.0.** Marlin is a new App Store app record. The medit history
  (a 2.10.0 that was rejected under Guideline 4.3(a) for a name/concept collision)
  belongs to the OLD medit app record, not Marlin — so Marlin's public version starts
  at **1.0.0**, not the medit arc. See `docs/app-store/MARLIN-SPECIFICS.md`.
- **Two channels, one source + version** (Publishing Doctrine §4.1): Mac App Store
  (**Apple Distribution** identity, sandboxed, Apple review — no notarization) AND
  direct download (**Developer ID**, notarized + stapled `.zip` on GitHub — pipeline
  already proven, `scripts/release-signed.sh`). Two builds from the same tagged
  commit; never re-sign one into the other.
- **Enrollment: Individual** (legal name **Jason M. Schwefel**). The App Store
  **seller/developer name shown publicly is that legal name** — there is no business
  entity. Individual = one seat; Account-Holder-only steps are the owner personally
  (an agent cannot be delegated them — Publishing §5).
- **Labor split:** the agent drives/drafts everything not portal-gated (pipeline,
  doc freshening, metadata drafts, screenshot composition); the owner does the Apple
  App Store Connect portal steps (agreements, app record, App Privacy, submit) and
  approves drafts. **Screenshot CAPTURE is owner-gated — the agent asks first every
  time** (it drives the app / takes over the screen).

---

## ✅ Done

- **App Sandbox enabled** — `App/marlin.entitlements`:
  `com.apple.security.app-sandbox` + `com.apple.security.files.user-selected.read-write`.
  Minimal entitlements; no temporary-exception entitlements (which draw review
  scrutiny).
- **Security-scoped bookmarks** for sidebar roots — resolve with `.withSecurityScope`,
  `startAccessingSecurityScopedResource`, stale-refresh, re-persist
  (`SidebarViewController`). This is the sandbox-correct way to remember folder
  access across launches.
- **Hardened Runtime** — `ENABLE_HARDENED_RUNTIME = YES` in the project.
- **No sandbox-incompatible APIs** — no `NSTask`/`Process`/`system()`/`fork`/
  `popen`, no private APIs, no `performSelector` tricks. Pure AppKit + public
  frameworks. Printing uses public `NSPrintOperation`.
- **No network, accounts, or analytics** — nothing to declare beyond "no data
  collected" on the privacy nutrition label.
- **`LSApplicationCategoryType`** = `public.app-category.developer-tools` (Info.plist).
- **`ITSAppUsesNonExemptEncryption`** = `false` (Info.plist) — pre-answers the
  export-compliance question so uploads aren't gated on it.
- **`NSHumanReadableCopyright`** set (Info.plist) — "Copyright © 2026 Jason M.
  Schwefel. Apache-2.0-licensed."
- **Versioning** — `CFBundleShortVersionString` = **1.0.0** (marketing version);
  build number auto-stamped from the git commit count by `scripts/set-build-number.sh`
  (updates both `CFBundleVersion` and `CURRENT_PROJECT_VERSION`). Run it before any
  release/archive build so each upload gets a unique, increasing build number.
- **`DEVELOPMENT_TEAM` set** — `P46UWRKPX9` in both build configs;
  `scripts/ExportOptions-AppStore.plist` carries the same Team ID. Automatic signing
  resolves the Apple Distribution cert/profile from it. (Team ID is NOT a secret —
  Publishing §1.)
- **Signing identities present + escrowed** — **Apple Distribution** (signs the `.app`)
  and **Mac Installer Distribution** / "3rd Party Mac Developer Installer" (signs the
  store `.pkg`). Both in the login keychain and escrowed — see `SUBMIT-NOTES.md`.
- **Licenses** — top-level `LICENSE` (Apache-2.0) + `THIRD-PARTY-LICENSES.md`
  (HighlighterSwift MIT, highlight.js BSD-3, swift-markdown Apache-2.0). All
  App-Store-compatible.
- **Screenshots** — captured in `docs/images/` (see `docs/images/README.md`); App
  Store listing screenshots are derived from these.
- **Universal build** — builds `x86_64 arm64`.
- **Document types / UTIs** — `CFBundleDocumentTypes` + `LSItemContentTypes`
  declared (plain text, source, Markdown).
- **Demo video** — Guideline 2.1 demo screen recording done, frame-0 verified
  (`docs/app-store/appstore-demo.mov`); attached to App Review by the pipeline.

---

## App Store Connect setup

The paid Apple Developer Program membership (Individual — Jason M. Schwefel) and an
App Store Connect record are live. The one-time, website-only steps (create the app
record, publish App Privacy) are STEP 1 of `docs/app-store/SUBMIT-STEPS.md`; the rest
is automated by `scripts/ship-it.sh`.

1. **Developer Team / signing**
   - `DEVELOPMENT_TEAM` = `P46UWRKPX9` set in the project (both configs).
   - Signing is `CODE_SIGN_STYLE = Automatic` — it resolves the **Apple Distribution**
     cert/profile from the team for an App Store archive.
   - The archive signs for App Store distribution at export (`build-appstore.sh`).
2. **App Store Connect record** — bundle ID **`io.github.jschwefel-workshop.marlin`**
   (permanent once submitted). App name **"Marlin: Text & Markdown Editor"**. The app
   record is created once on the ASC website (no API — Apple returns 403 by design);
   the bundle ID is registered via the API by the pipeline.
   - **Seller/developer name shown publicly = your legal name, "Jason M. Schwefel"**
     (Individual enrollment; no business entity). The in-app copyright matches
     `LICENSE` and the seller name — all consistent.
3. **Provisioning** — a Mac App Store provisioning profile (auto-managed via
   `Automatic` signing + `-allowProvisioningUpdates`).
4. **Archive & upload** — `scripts/build-appstore.sh` archives universal and exports
   the signed `.pkg`; `fastlane mac submit_binary` uploads + submits. Notarization is
   **not** needed for App Store (that's for direct distribution); App Store has its
   own review.
5. **App Store metadata** (pushed by `fastlane mac metadata` from `fastlane/metadata/`)
   - Name, subtitle, description, keywords, support URL, marketing URL.
   - **Privacy nutrition label:** "Data Not Collected" (published once on the ASC
     website — STEP 1.2), plus the **Privacy Policy URL** (`PRIVACY.md` on GitHub).
   - **Screenshots** at required resolutions (derived from `docs/images/`).
   - Category: Developer Tools (matches `LSApplicationCategoryType`).
   - Age rating (4+); **pricing: Free** (Price Tier 0, no in-app purchases).
6. **Export compliance** — pre-answered via `ITSAppUsesNonExemptEncryption = false`;
   confirmed in App Store Connect at submission.

---

## Pre-submission verification (run before each upload)

```sh
# Pre-flight: verify everything App Store review checks that doesn't need an
# account (plist keys, sandbox, hardened runtime, no private/forbidden APIs).
scripts/appstore-preflight.sh

# Build the App Store archive + export an uploadable package. Stamps the build
# number, runs tests, archives universal, exports the signed .pkg.
scripts/build-appstore.sh
```

### Things review commonly flags — already handled
- ❌ *Uses a private API* — none.
- ❌ *Not sandboxed* — sandboxed.
- ❌ *Requests broad file access without justification* — only user-selected R/W.
- ❌ *Crashes on launch / no functionality* — 485 tests; ships working.
- ❌ *Missing privacy policy for data collection* — collects no data; policy still
  provided (`PRIVACY.md`) and its URL set in the listing.

---

## Decisions

- **App name** — ✅ "Marlin: Text & Markdown Editor" (resolved after the medit /
  Guideline 4.3(a) rebrand).
- **Version** — ✅ 1.0.0 (first release under the Marlin name).
- **License** — ✅ Apache-2.0 (set in `LICENSE`, README, Info.plist).
- **Copyright** — ✅ Jason M. Schwefel (individual). Set in Info.plist.
- **Pricing** — ✅ Free (Tier 0, no IAP).
- **Bundle ID** — ✅ `io.github.jschwefel-workshop.marlin` (permanent once submitted).
- **Build number** — ✅ auto from git commit count (`scripts/set-build-number.sh`).
