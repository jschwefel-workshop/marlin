# marlin — Mac App Store Submission Runbook (v2.10.0 debut)

Status of everything needed to ship marlin on the Mac App Store, and the plan of
record for the **v2.10.0** App Store debut. Items are grouped by whether they can
be done **without** an Apple Developer account (pre-tackled here) vs. **blocked**
on the account / App Store Connect setup.

marlin is unusually well-prepared: the App Sandbox + security-scoped-bookmark
foundation (the part that usually requires the most rework) is already correct.

## v2.10.0 plan (decided 2026-08-13)

- **Two channels, one source + version** (Publishing Doctrine §4.1): Mac App Store
  (**Apple Distribution** identity, sandboxed, Apple review — no notarization) AND
  direct download (**Developer ID**, notarized + stapled `.zip` on GitHub — pipeline
  already proven, `scripts/release-signed.sh`). Two builds from the same tagged
  commit; never re-sign one into the other.
- **v2.10.0 bundles the pending fixes** (Show-Invisibles crash, PgUp/PgDn caret,
  Home-on-wrapped) — no interim release. MINOR bump 2.9.3 → 2.10.0 (new distribution
  + fixes, no breaking change).
- **Enrollment: Individual** (legal name **Jason M. Schwefel**). The App Store
  **seller/developer name shown publicly is that legal name** — there is NO business
  entity (earlier "business" language in this doc was wrong and is corrected below).
  Individual = one seat; Account-Holder-only steps are the owner personally (an agent
  cannot be delegated them — Publishing §5).
- **Labor split:** the agent drives/drafts everything not portal-gated (pipeline,
  doc freshening, metadata drafts, screenshot composition); the owner does the Apple
  App Store Connect portal steps (agreements, app record, submit) and approves drafts.
  **Screenshot CAPTURE is owner-gated — the agent asks first every time** (it drives
  the app / takes over the screen).

---

## ✅ Done (no account required)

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
- **`NSHumanReadableCopyright`** set (Info.plist).
- **Versioning** — `CFBundleShortVersionString` = the marketing version (currently
  2.9.3; **v2.10.0** for this release); build number auto-stamped from the git commit
  count by `scripts/set-build-number.sh` (updates both `CFBundleVersion` and
  `CURRENT_PROJECT_VERSION`). Run it before any release/archive build so each
  upload gets a unique, increasing build number.
- **`DEVELOPMENT_TEAM` set** — `P46UWRKPX9` in both build configs (commit `5d8e6a0`);
  `scripts/ExportOptions-AppStore.plist` carries the same Team ID. Automatic signing
  resolves the Apple Distribution cert/profile from it. (Team ID is NOT a secret —
  Publishing §1.)
- **Licenses** — top-level `LICENSE` (MIT) + `THIRD-PARTY-LICENSES.md` (HighlighterSwift
  MIT, highlight.js BSD-3, swift-markdown Apache-2.0). All App-Store-compatible.
- **Screenshots** — 16 captured in `docs/images/` (see `docs/images/README.md`);
  App Store listing screenshots can be derived from these.
- **Universal build** — builds `x86_64 arm64`.
- **Document types / UTIs** — `CFBundleDocumentTypes` + `LSItemContentTypes`
  declared (plain text, source, Markdown).

---

## ⛔ Blocked on the Apple Developer account / App Store Connect setup

These need the paid Apple Developer Program membership (Individual — Jason M.
Schwefel) and an App Store Connect record. Do them once the account is live:

1. **Developer Team / signing**
   - ✅ `DEVELOPMENT_TEAM` = `P46UWRKPX9` already set in the project (both configs).
   - Signing is `CODE_SIGN_STYLE = Automatic` — it resolves the **Apple Distribution**
     cert/profile from the team for an App Store archive. (The Apple Distribution
     identity already exists on the machine.)
   - Confirm the archive signs for App Store distribution at export (`build-appstore.sh`).
2. **App Store Connect record**
   - Create the app with bundle ID **`io.github.jschwefel-workshop.marlin`** (decided; permanent
     once submitted).
   - **Seller/developer name shown publicly = your legal name, "Jason M. Schwefel"**
     (Individual enrollment; there is no business entity). The in-app copyright
     (`NSHumanReadableCopyright` = "Copyright © 2026 Jason M. Schwefel. MIT-licensed.")
     matches `LICENSE` and the seller name — all consistent.
   - Register the bundle ID as an **App ID** with the App Sandbox capability.
3. **Provisioning** — a Mac App Store provisioning profile (auto-managed via
   `Automatic` signing once the team is set).
4. **Archive & upload** — `xcodebuild archive` → `xcodebuild -exportArchive` with
   an App Store export options plist, then upload via Xcode Organizer or
   `xcrun altool`/`notarytool`-equivalent (`xcrun altool --upload-app` /
   Transporter). Notarization is **not** needed for App Store (that's for direct
   distribution); App Store has its own review.
5. **App Store metadata** (App Store Connect web UI)
   - Name, subtitle, description, keywords, support URL, marketing URL.
   - **Privacy nutrition label:** "Data Not Collected."
   - **Screenshots** at required resolutions (derive from `docs/images/`).
   - Category: Developer Tools (matches `LSApplicationCategoryType`).
   - Age rating (4+); **pricing: Free** (decided — Price Tier 0, no in-app
     purchases).
6. **Export compliance** — already pre-answered via `ITSAppUsesNonExemptEncryption
   = false`; confirm in App Store Connect at submission.

---

## Pre-submission verification (run before each upload)

```sh
# Pre-flight: verify everything App Store review checks that doesn't need an
# account (plist keys, sandbox, hardened runtime, no private/forbidden APIs).
scripts/appstore-preflight.sh

# Build the App Store archive + export an uploadable package. Stamps the build
# number, runs tests, archives universal. Stops before export until the Team ID
# is filled into scripts/ExportOptions-AppStore.plist.
scripts/build-appstore.sh

# 4. Validate the archive against App Store rules (catches most rejections early)
#    (via Xcode Organizer “Validate App”, or xcodebuild -exportArchive then altool)
```

### Things review commonly flags — already handled
- ❌ *Uses a private API* — none.
- ❌ *Not sandboxed* — sandboxed.
- ❌ *Requests broad file access without justification* — only user-selected R/W.
- ❌ *Crashes on launch / no functionality* — 350+ tests; ships working.
- ❌ *Missing privacy policy for data collection* — collects no data.

---

## Decisions

- **Copyright** — ✅ Jason M. Schwefel (individual). Set in Info.plist + LICENSE.
- **Pricing** — ✅ Free (Tier 0, no IAP).
- **Bundle ID** — ✅ `io.github.jschwefel-workshop.marlin` (kept; permanent once submitted).
- **Build number** — ✅ auto from git commit count (`scripts/set-build-number.sh`).

### Still open
- **App Store name** — "marlin" may be taken; have a fallback (e.g. "marlin — Text
  Editor"). Check availability in App Store Connect when reserving the name.
