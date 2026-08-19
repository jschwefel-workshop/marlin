# Marlin — App Store deploy: background notes

Reference for `SUBMIT-STEPS.md`. The "why" behind each step, the researched facts, the
signing-cert details, and recovery paths. You don't need this to deploy — only to
understand or repair the pipeline.

---

## What is and isn't automatable (researched against the live API, Aug 2026)

| Action | Automatable? | Evidence |
|---|:---:|---|
| Register a **bundle id** | ✅ API | `POST /v1/bundleIds` → `201`. |
| Create the **app record** | ❌ never | `POST /v1/apps` → `403 "The resource 'apps' does not allow 'CREATE'"`. Apple docs: *"Don't use this API to create new apps; instead, create new apps on the App Store Connect website."* |
| Metadata, age rating, screenshots | ✅ API | `fastlane deliver` with the API key. |
| Build upload + submit for review | ✅ API | `fastlane deliver` (submit lanes). |
| Attach the **demo video** | ✅ API | `appStoreReviewAttachments`: POST create → PUT bytes → PATCH `uploaded` + md5. |
| **App Privacy** ("Data Not Collected") | ❌ website | No API for privacy details; ASC website, once per app. |

**The two genuinely-manual steps are BOTH one-time-per-app, not per-deploy:** create the
app record, and publish App Privacy. Everything per-deploy is automated.

### Why the app record can't be scripted
Apple deliberately blocks programmatic app creation to discourage bulk/duplicate apps.
Creating one needs an interactive Apple ID login + 2FA (the ASC website, or
`fastlane produce` which drives the same portal login). The App-Manager API key — and any
API key — gets a 403. This is a design decision, not a permissions gap; no role escalates
past it.

Sources:
- <https://developer.apple.com/forums/thread/746582> (no create-app API endpoint)
- <https://www.developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app>
- <https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/>

---

## Identity

- **Account Holder:** `jschwefel@icloud.com` (verified via `GET /v1/users` → role
  ACCOUNT_HOLDER/ADMIN). Individual enrollment, Team `P46UWRKPX9`.
- **Git commit author** on this repo is a *separate* identity from the Apple ID and is
  intentionally left as-is on historical/dated docs.
- The `com.autopilot.*` bundle ids visible on the account are Developer-Portal
  *identifiers* Xcode auto-created for the AutoPilot test host — NOT App Store app
  records. Registering a bundle id ≠ registering an app.

---

## Signing certificates

Two identities are needed and both are in the login keychain + escrowed:

- **Apple Distribution** — signs the `.app`. Escrowed in
  `iCloud/Developer/Apple/Signing/AppleIdentities-ALL-P46UWRKPX9-20260806.p12`.
- **Mac Installer Distribution** (a.k.a. *"3rd Party Mac Developer Installer"*) — signs
  the App Store `.pkg`. **Distinct from Developer ID Installer** (which is direct-download
  only; wrong purpose OID for the store). Created 2026-08-17 via the ASC API (cert id
  `R295MYP52X`, exp 2027-08-17), escrowed to
  `iCloud/Developer/Apple/Signing/MacInstallerDistribution-P46UWRKPX9-20260817.p12`
  + 1Password ("Mac Installer Distribution (.p12) passphrase — P46UWRKPX9") + a recovery
  README in `iCloud/Developer/Apple/_key-recovery/`.

Confirm both any time:
```
security find-identity -v | grep -E "Apple Distribution|3rd Party Mac Developer Installer"
```

### History (why the installer cert was a wall)
A prior run self-provisioned the installer cert with a temporary Admin key and **never
escrowed the private key**, so it was lost and had to be re-created from scratch. Escrow
now prevents recurrence.

### Recovery — only if a signing identity is missing
1. **Restore from escrow:**
   ```
   security import "<iCloud>/Developer/Apple/Signing/<file>.p12" \
     -k login.keychain-db -P "<passphrase from 1Password>" \
     -T /usr/bin/productsign -T /usr/bin/productbuild
   ```
2. **Re-create the installer cert** (escrow also gone) — needs an **Admin** ASC key
   (App-Manager returns 403 for cert creation):
   ```
   ADMIN_KEY_ID=<id> ADMIN_ISSUER_ID=<uuid> \
   ADMIN_KEY_PATH=~/.appstoreconnect/private_keys/AuthKey_<id>.p8 \
   scripts/provision-installer-cert.sh
   ```
   It creates the cert, imports it, escrows the `.p12`, prints the passphrase to store in
   1Password + the recovery README. **Then revoke the temporary Admin key.**

---

## Build + sign details (`scripts/build-appstore.sh`)

1. Stamp a unique, increasing build number from the commit count.
2. Archive universal (x86_64 + arm64), Release → `build/marlin.xcarchive`.
3. Export for App Store → `build/appstore-export/*.pkg`. `xcodebuild -exportArchive
   -allowProvisioningUpdates` signs the `.app` with Apple Distribution and wraps a `.pkg`
   signed with the installer cert; the flag fetches/refreshes the App Store provisioning
   profile (it does not create certs — they exist). `ExportOptions-AppStore.plist` sets
   `method: app-store`, `teamID: P46UWRKPX9`.

Verify before upload (Gatekeeper *will* reject a store `.pkg` locally — expected; never
install it to test):
```
pkgutil --check-signature build/appstore-export/*.pkg   # → "3rd Party Mac Developer Installer"
```

---

## fastlane lane notes

- fastlane is a **Homebrew** install (`/opt/homebrew/bin/fastlane`) — invoke `fastlane`,
  **not** `bundle exec fastlane` (there is no Gemfile).
- **First-app landmine (fastlane #20538):** the plain `submit` lane crashes on a
  brand-new app (its metadata path fetches a review-detail that doesn't exist yet). The
  pipeline uses **`submit_binary`** instead — upload + submit without re-running the
  crashing metadata step. Metadata + age rating are pushed separately by the `metadata`
  lane.
- **Pricing** is intentionally NOT set through `deliver` — deliver 2.237.0 sends a removed
  `availableInNewTerritories` attribute and Apple rejects the whole request. Marlin is
  Free (a new app defaults to no price); set price in the ASC UI if ever needed.
- App Review **contact + notes** live in `fastlane/metadata/review_information/`
  (file-per-field); `deliver` reads them automatically.

---

## Post-approval

The `v1.0.0` git tag is a promise that this exact state shipped — cut it **only after
Apple approves**, never before:
```
git tag v1.0.0 && git push origin v1.0.0
```
