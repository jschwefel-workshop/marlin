# App Store submission — reusable blueprint

A repeatable, mostly-automated path to submit a native macOS app to the Mac App Store
with fastlane + the App Store Connect API. Written generically; per-app values live in
[`MEDIT-SPECIFICS.md`](MEDIT-SPECIFICS.md) (copy it per app). Marlin is the worked example.

The design goal: **one manual portal step ever (App Privacy), one Admin action ever
(originate the installer cert), everything else automated on every release.**

---

## Prerequisites (one-time, per Apple account)

- Apple Developer Program active.
- An **App Store Connect API key** for automation (role **App Manager** is enough for
  metadata/version/build/submit — NOT for creating certificates; see Signing).
- The key stored so builds can read it: Key ID, Issuer ID, and the `.p8` path in env vars
  `ASC_KEY_ID` / `ASC_ISSUER_ID` / `ASC_KEY_PATH` (a gitignored `fastlane/.env` works;
  the `.p8` never enters git).

## Prerequisites (one-time, per app)

- App ID registered (explicit bundle id).
- App record created in App Store Connect.
- **★ App Privacy → answer AND click *Publish* in ASC.** This is THE one genuine manual
  step and the last thing that blocks submission if skipped. Verified (2026-08-13, three
  ways) that publishing app privacy is NOT in the App Store Connect API at all: the API
  docs have zero "data usage" entries, and the live `apps/{id}` resource exposes no
  privacy/data-usage relationship (every `appDataUsages*` path 404s). So it must be done
  by hand: ASC → your app → **App Store → Trust & Safety → App Privacy** → answer (for a
  no-data app: **"Data Not Collected"**) → **click Publish** (top-right). It PERSISTS
  across versions — do it once per app, never again unless your data practices change.
  Symptom if you forget: submission fails with *"You must have published answers to your
  app's data usages."*
- A reachable **privacy policy URL** (App Review checks it).

These are also required before a version can be submitted (all API-settable — the
`submit` pipeline / a direct API call handles them, but a brand-new app has none):
- **Copyright** string on the version (e.g. `2026 <Name>`).
- **Pricing** set — even Free must be explicitly set (a free `appPriceSchedule`); a new
  app has no price and Apple blocks submission until one exists.
- **App Review contact** (first/last name, email, and a **phone with country code** — the
  phone is required). Set once; persists across versions.

---

## ★★ FIRST submission of ANY app: Guideline 2.1 review information (DO NOT SKIP)

**Every app is submitted for the first time exactly once, and a first submission almost
always draws a Guideline 2.1 "Information Needed" request** — even a trivial, offline,
no-login app. Over 40% of unresolved review issues are 2.1. Getting the submission to pass
the API validation is NOT the same as giving App Review what it needs; the API never asks
for any of this. **A getting-it-accepted-by-the-machine submission with an empty/one-line
Notes field WILL get rejected under 2.1.** Prepare all of this BEFORE the first submit.

Two parts:

**A. App Review Information → Notes field** — answer ALL of these, in the Notes, up front
(they are asked of every new app regardless of how simple it is):
1. **What the app does + target audience** — the problem it solves and value it provides.
2. **Devices + OS tested on** before submitting (e.g. "Mac, Apple Silicon + Intel, macOS
   <latest>").
3. **How to set up and access the main features** — including any required login
   credentials or **sample files** (attach a sample file if the app opens documents).
4. **External services/tools/platforms** used for core functionality — data providers,
   auth, payment, AI, analytics, etc. **If none, say "None."** (Silence reads as "unknown.")
5. **Regional differences** — or explicitly confirm the app works consistently everywhere.
6. **Regulated industry / protected third-party material** — provide docs, or state N/A.
7. **Demo account credentials** if the app has any login/gated content (N/A if it doesn't —
   but say so).

**B. A screen recording** — a first submission for a new app is asked for a screen recording
captured on a **physical device running the latest OS**, that **starts with launching the
app** and shows the typical user flow through the core features. Include, if present:
account/login/deletion, paid content/purchase flows, user-generated content + reporting/
blocking, and any permission prompts (location, contacts, camera, ATT, etc.). A simple app
with none of those just shows its core features. **The recording is NOT a Notes item and has
no API path — it is supplied as a Resolution Center reply / attachment.** Have it ready.

Keep a per-app `REVIEW-NOTES.md` with the Notes text pre-written and a resubmit checklist
(see Marlin's `REVIEW-NOTES.md` for the worked example). Put the Notes in the version's App
Review Information; re-use it every version.

---

## Signing (the part that trips everyone up)

An App Store upload is a **`.pkg` signed with a "Mac Installer Distribution" certificate.**
A *Developer ID Installer* cert is for direct download, NOT the store — not a substitute.

**Creating any distribution certificate requires an ADMIN App Store Connect API key.**
Developer / App Manager / Marketing cannot ([Apple role permissions]). This is true whether
you use `xcodebuild -allowProvisioningUpdates`, `fastlane match`, or the raw API.

**Standard here: fastlane `match`, so Admin is needed exactly ONCE.**

1. **Owner:** create a *temporary* **Admin** ASC API key (App Store Connect → Users and
   Access → Integrations → App Store Connect API → generate, role Admin).
2. Set up a private git repo for match storage (encrypted certs live here). Add a
   `fastlane/Matchfile` pointing at it.
3. Originate the certs, including the installer cert, with the temporary Admin key:
   ```sh
   ASC_KEY_ID=… ASC_ISSUER_ID=… ASC_KEY_PATH=…/AuthKey_ADMIN.p8 \
     bundle exec fastlane match appstore --additional_cert_types mac_installer_distribution
   ```
   (`match` creates + encrypts + pushes the "Apple Distribution" and "Mac Installer
   Distribution" certs and the App Store profile.)
4. **Owner:** REVOKE the temporary Admin key. No Admin credential remains in any build env.
5. Every build afterward runs `match appstore` in **readonly** mode with the ordinary
   App-Manager key — it FETCHES the certs, never creates. No Admin ever again.

*Alternatives (documented, not chosen): an Admin key wired into every export
(`-allowProvisioningUpdates`) — simplest but a powerful key lives in the build env; or a
one-time manual cert via Xcode/portal + manual signing — least automated.*

---

## The build + submit pipeline (every release)

Version lives in one place — the project's marketing version — and fastlane derives the
ASC version from the build, so a release is:

1. **Bump the version** (Info.plist `CFBundleShortVersionString` + project
   `MARKETING_VERSION`). Build number is stamped from commit count at build time.
2. **Tests are a gate** — run the unit suite green before building. (On this machine the
   GUI suite steals focus; the build script skips it with `MEDIT_SKIP_TESTS=1` when tests
   were already run.)
3. **Build BOTH signed artifacts** — a release has two, and building one does NOT produce
   the other. Build both every release:
   - **App Store** — `scripts/build-appstore.sh` → `.pkg` (Apple Distribution app + Mac
     Installer Distribution installer). For upload ONLY — Gatekeeper **rejects** it, so it
     will NOT run locally. Never install the `.pkg` to test.
   - **Direct download** — `scripts/release-signed.sh` → `marlin-v<VER>.zip` (**Developer ID
     Application**, notarised + stapled). This is the **runnable** build: Gatekeeper accepts
     it, it installs and launches. **Install this one to run/demo/test the shipped version,
     and to publish the direct-download release.** (Same source/version as the store build.)
4. **Submit** — `fastlane mac submit`:
   uploads the `.pkg`, pushes all metadata + the **age rating**
   (`fastlane/metadata/rating_config.json` → API), sets pricing/compliance/IDFA, and
   **Submit for Review**. Release option is **automatic after approval**
   (`automatic_release: true` → `releaseType AFTER_APPROVAL`): once Apple approves, the app
   goes live on its own, no separate Release click. The whole submission is automated.

### What's automated vs. manual

- **Automated (API key):** version, all text metadata, category, pricing (free), screenshots
  upload, build selection, **age rating**, export compliance, content rights, IDFA, Submit.
- **Manual, once per app:** App Privacy ("Data Not Collected"), App Review contact (verify current).
- **Admin, once ever:** originate the installer cert (then revoke the Admin key).

---

## Files this blueprint expects in the repo

- `fastlane/Fastfile` — lanes: `metadata`, `screenshots`, `release`, `submit`.
- `fastlane/Deliverfile` — category, price tier, version-from-Info.plist.
- `fastlane/Appfile` — bundle id, apple id, team id.
- `fastlane/metadata/en-US/*.txt` — the listing text (one file per field).
- `fastlane/metadata/rating_config.json` — age-rating answers (pushed via API).
- `fastlane/.env` (gitignored) — `ASC_*` key ids + `.p8` path.
- `fastlane/Matchfile` — match storage repo (once signing is set up).
- `scripts/build-appstore.sh` — archive + self-provisioning export → `.pkg`.
- `scripts/ExportOptions-AppStore.plist` — `method: app-store-connect`, team id, automatic signing.

[Apple role permissions]: https://developer.apple.com/help/app-store-connect/reference/role-permissions/
