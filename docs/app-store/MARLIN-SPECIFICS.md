# Marlin — App Store specifics

The concrete values that fill [`BLUEPRINT.md`](BLUEPRINT.md) for marlin. See also
[`APPLE-PORTAL-STEPS.md`](APPLE-PORTAL-STEPS.md) (owner steps) and
[`APP-STORE-WORKLOG.md`](APP-STORE-WORKLOG.md) (live status/facts).

## Identity
| Field | Value |
|---|---|
| Bundle ID | `io.github.jschwefel-workshop.marlin` |
| Team ID | `P46UWRKPX9` |
| ASC app id | _(none yet — Marlin is a NEW app record; created when the owner registers the bundle id)_ |
| App record name | `Marlin: Text & Markdown Editor` |
| SKU | `Marlin` |
| Category | `DEVELOPER_TOOLS` |
| Price | Free (tier 0) |

## Automation credentials (App Manager — metadata/build/submit)
- Key ID `UU57HJ85V8`, Issuer ID `c496b8e1-2e58-434c-8972-8eab97ec6db0`,
  `.p8` at `~/.appstoreconnect/private_keys/AuthKey_UU57HJ85V8.p8`.
- Wired in `fastlane/.env` (gitignored) + `ASC_DEFAULTS` fallback in the Fastfile.
- **This key is App Manager — it CANNOT create the installer cert** (see BLUEPRINT Signing).

## Signing assets present on this Mac
- ✅ Apple Distribution: JASON M SCHWEFEL (P46UWRKPX9) — app binary signing.
- ✅ Developer ID Application + Developer ID Installer — direct-download channel only.
- ❌ **Mac Installer Distribution — MISSING.** This is why `scripts/build-appstore.sh`
  export fails ("No signing certificate 'Mac Installer Distribution' found" /
  "Cloud signing permission error"). Needs the one-time Admin origination (BLUEPRINT Signing).

## Age rating (automated → 4+)
`fastlane/metadata/rating_config.json` — all frequency items `NONE`, all booleans `false`.
Pushed via the API by `metadata` / `submit` lanes.

## Commands
```sh
# Build the signed .pkg (skip the focus-stealing test gate if tests already ran green):
MEDIT_SKIP_TESTS=1 scripts/build-appstore.sh

# Push metadata + age rating only (no binary, no submit) — good first live test:
cd fastlane && bundle exec fastlane mac metadata

# Full submission (build + upload + submit for review):
cd fastlane && bundle exec fastlane mac submit
```

## Current status (2026-08-13) — ✅ SUBMITTED, WAITING_FOR_REVIEW
Marlin has **not been submitted** yet. It is a fresh app at **1.0.0**; the medit history (a 2.10.0 that was rejected under 4.3(a) for a name/concept collision) belongs to the OLD medit app record, not Marlin.
both `WAITING_FOR_REVIEW`. Release option: **Automatic after approval** (`releaseType =
AFTER_APPROVAL`) — goes live on its own once Apple approves, no Release click.

How it got there (all verified via ASC API):
- Version **1.0.0**; full `swift test` green (485/0).
- ✅ Signed `.pkg` — installer cert self-provisioned by `xcodebuild -allowProvisioningUpdates`
  + the **temporary Admin key `53JMS944WU`** (App-Manager key cannot; see BLUEPRINT Signing).
  The cert is **cloud-managed**, so future exports re-need an Admin key UNTIL a local
  (match) cert is set up. **Revoke the temp Admin key** once no longer needed.
- ✅ Metadata (en-US), 10 screenshots (1280×800), age rating 4+ (via API),
  copyright, **free pricing** (appPriceSchedule), content rights, IDFA, App Review contact.
- ✅ **App Privacy Published** (manual, one-time — the final blocker; not API-automatable).
- Screenshots for deliver live in `fastlane/screenshots/en-US/` (copied from `screenshots/`).

Submission lanes used: `submit_binary` (upload+submit, skips metadata to dodge fastlane
#20538), then `submit_only` (submit already-uploaded build). Age rating, copyright, pricing,
review-contact, and the final submit were done via direct ASC API calls where deliver choked.

### Two channels — BUILD BOTH per release
A release has TWO separate signed artifacts. Building one does NOT produce the other:
- **App Store** — `scripts/build-appstore.sh` → `.pkg`, **Apple Distribution** signed. For
  App Store upload ONLY; Gatekeeper **rejects** it, so it does NOT run locally. Do not try to
  install it to test.
- **Direct download** — `scripts/release-signed.sh` → `build/marlin-v<VER>.zip`, **Developer ID
  Application** signed + **notarised + stapled**. This is the runnable version: Gatekeeper
  accepts it, it installs and launches, and it's what a non-store user downloads. **Install
  THIS one locally** to run/demo/test the shipped build.

**1.0.0 status:** App Store `.pkg` submitted (above). Developer-ID **`build/marlin-v1.0.0.zip`**
built 2026-08-14 (notarised, stapled, Gatekeeper-accepted, build 328) and **installed to
`/Applications/marlin.app`** — that is the runnable 1.0.0. (An earlier `build/marlin-v2.9.3.zip`
from 2026-08-08 was only a pipeline proof, NOT 1.0.0 — do not confuse them.)
