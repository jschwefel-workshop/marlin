# Marlin — App Store submission

Marlin is a **brand-new app** (bundle id `io.github.jschwefel-workshop.marlin`),
submitted fresh at **1.0.0**.

---

## ⚡ QUICK START — run one script

```
cd ~/repositories/jschwefel-workshop/marlin
scripts/ship-it.sh
```

That's it. `ship-it.sh` does the whole first submission in the correct order and
**stops only at the two browser steps Apple gives no API for**, printing exactly what to
click each time and waiting for you to press Return:

- **(A) Register the bundle id** — only if it isn't registered yet (the script checks and
  tells you). Usually already done.
- **(B) App Privacy → Publish** — "Data Not Collected", once per app, portal only.

Everything else — create the app record, push metadata + age rating, build + sign +
export the `.pkg`, upload it, submit for review, and attach the demo video — is automated.
When it finishes, Marlin is submitted; it goes live automatically once Apple approves.

**After Apple APPROVES (not before), tag the release:**
```
git tag v1.0.0 && git push origin v1.0.0
```

**If something fails mid-run**, the script prints the exact error and stops; nothing is
left half-done that a re-run can't pick up. The sections below explain each stage and
the recovery paths — you only need them if a step errors.

---

## What's automated vs. manual (verified this session against the live API + the scripts)

- **Automated** (App Store Connect API via the App-Manager key `UU57HJ85V8`): create the
  app record, metadata, age rating (4+), copyright/IDFA/export-compliance/content-rights,
  **App Review contact + Notes** (`fastlane/metadata/review_information/`), build upload,
  submit for review, and **attaching the demo video** (`appStoreReviewAttachments` API).
- **Manual — genuinely no API, once each:**
  1. **Register the bundle id** (only if not already registered).
  2. **App Privacy → Publish** — portal only, once per app.
- **Pricing** is NOT set via fastlane (a `deliver` bug rejects the request) — Marlin is
  Free and a new app defaults to no price; if a price ever needs setting, do it in the
  ASC UI. Not a blocker for a free app.

**Signing certs — RESOLVED (2026-08-17):** both required identities are in the login
keychain and escrowed (Apple Distribution + Mac Installer Distribution). `ship-it.sh`
checks for them and refuses to run if either is missing. Recovery: Step 0c.

---

## Step 0 — one-time prerequisites (do these first, by hand)

**0a. API credentials — DONE.** `fastlane/.env` copied from medit (App-Manager key
UU57HJ85V8, issuer, `.p8` at `~/.appstoreconnect/private_keys/AuthKey_UU57HJ85V8.p8`).
`submit-appstore.sh check` confirms it.

**0b. Register the bundle id** (portal): developer.apple.com → Certificates, IDs &
Profiles → Identifiers → **+** → App IDs → App → description "Marlin",
bundle id `io.github.jschwefel-workshop.marlin`. *(Or let `produce` in Step 1 create
it — check the portal after.)*

**0c. Signing certs — RESOLVED (2026-08-17). Both certs present + escrowed; no action for a normal run.**
- **Apple Distribution** (signs the `.app`): ✅ in the keychain (team P46UWRKPX9), escrowed
  in `AppleIdentities-ALL-P46UWRKPX9-20260806.p12`.
- **Mac Installer Distribution** = *"3rd Party Mac Developer Installer"* (signs the App
  Store `.pkg`): ✅ created 2026-08-17 via the ASC API, imported to the login keychain,
  and escrowed to **iCloud `Developer/Apple/Signing/MacInstallerDistribution-P46UWRKPX9-20260817.p12`**
  + **1Password** ("Mac Installer Distribution (.p12) passphrase — P46UWRKPX9") + a
  recovery README in iCloud `Developer/Apple/_key-recovery/`. Cert id `R295MYP52X`, exp 2027-08-17.
  Confirm any time with:
  ```
  security find-identity -v | grep "3rd Party Mac Developer Installer"
  ```

  **History (why this was a wall):** a prior agent self-provisioned this cert with a
  temporary Admin key and never escrowed the private key, so it was lost and had to be
  re-created from scratch. Escrow now prevents recurrence.

  **RECOVERY — only if the cert is ever lost** (keychain query above is empty):
  1. First try restoring from escrow:
     `security import "<iCloud>/…/MacInstallerDistribution-P46UWRKPX9-<date>.p12" -k login.keychain-db -P <passphrase from 1Password> -T /usr/bin/productsign -T /usr/bin/productbuild`
  2. If the escrow is also gone, RE-CREATE it. This needs an **Admin** ASC key
     (App-Manager returns 403 for cert creation). Generate a *temporary* Admin key
     (ASC → Users and Access → Integrations), then:
     ```
     ADMIN_KEY_ID=<id> ADMIN_ISSUER_ID=<uuid> \
     ADMIN_KEY_PATH=~/.appstoreconnect/private_keys/AuthKey_<id>.p8 \
     scripts/provision-installer-cert.sh
     ```
     It creates the cert, imports it, escrows the `.p12`, and prints the passphrase to
     store in 1Password + the recovery README. **Then revoke the temporary Admin key.**
     Publishing Doctrine §4a.0.

---

## Step 0d — package the app into an uploadable `.pkg` (SCRIPTED)

This is the build-and-sign half — turning source into a store-signable installer. It's
what `scripts/build-appstore.sh` automates; the sequence below is what it runs so an
agent can drive or debug it directly.

**Preconditions** (all true as of 2026-08-17): both signing certs in the keychain
(Step 0c), `fastlane/.env` present with the App-Manager ASC key, tree builds + tests
green. Verify fast:
```
scripts/appstore-preflight.sh          # sanity: certs, env, versions
security find-identity -v | grep -E "Apple Distribution|3rd Party Mac Developer Installer"
```

**The build:**
```
scripts/build-appstore.sh              # MEDIT_SKIP_TESTS=1 to skip the GUI test gate
```
It, in order:
1. **Stamps the build number** from the commit count (`scripts/set-build-number.sh`) —
   each upload needs a unique, monotonically increasing build number.
2. **Archives** universal (x86_64 + arm64), Release config →
   `build/marlin.xcarchive`.
3. **Exports for App Store** → `build/appstore-export/*.pkg`, using
   `xcodebuild -exportArchive -allowProvisioningUpdates` with the ASC key. The export
   signs the `.app` with **Apple Distribution** and wraps it in a `.pkg` signed with
   **3rd Party Mac Developer Installer** (the Mac Installer Distribution cert). The
   provisioning-updates flag lets it fetch/refresh the App Store provisioning profile;
   it does NOT need to create certs (they exist).
   - `ExportOptions-AppStore.plist` sets `method: app-store`, `teamID: P46UWRKPX9`.

**Verify the package before uploading** (the .pkg must be signed by the *installer*
cert, and Gatekeeper WILL reject it locally — that's expected; never `installer`-run it):
```
pkgutil --check-signature build/appstore-export/*.pkg   # expect "3rd Party Mac Developer Installer"
```

**Upload only** (rarely needed by hand — the stage list below does upload+submit together
via `fastlane mac submit_binary`; use this only to upload a `.pkg` in isolation):
```
xcrun altool --upload-app -f build/appstore-export/*.pkg -t macos \
  --apiKey UU57HJ85V8 --apiIssuer c496b8e1-2e58-434c-8972-8eab97ec6db0
```
*(Do NOT use the plain `fastlane mac submit` lane on a first submission — it crashes on a
brand-new app, fastlane #20538. `ship-it.sh` uses `submit_binary` instead.)*

This whole stage is what `ship-it.sh` step 3 automates; the stage list below covers the rest.

---

## What `ship-it.sh` runs, stage by stage (reference — you don't drive these by hand)

The orchestrator (`scripts/ship-it.sh`) runs these in order. Each stage is a proven
lane/script; this list is so you can read or resume a single stage if a run errors.

1. **Create the ASC app record** — `scripts/submit-appstore.sh create` (`fastlane produce`):
   name "Marlin: Text & Markdown Editor", en-US, bundle id, SKU "Marlin".
   → then **PAUSE (A)**: register the bundle id in the portal only if produce couldn't.
2. **Metadata + age rating** — `fastlane mac metadata`: description, keywords, subtitle,
   promo text, release notes, URLs, category (DEVELOPER_TOOLS), **5 screenshots**
   (`fastlane/screenshots/en-US/`), age rating 4+ (`metadata/rating_config.json`), and
   the App Review contact/notes (`metadata/review_information/`).
   → then **PAUSE (B)**: App Privacy → Publish (below).
3. **Build + sign + export** — `scripts/build-appstore.sh` → `build/appstore-export/*.pkg`
   (universal, sandboxed, Apple Distribution + installer cert; upload-only — Gatekeeper
   rejects it locally, never install it to test).
4. **Upload + submit** — `fastlane mac submit_binary`: uploads the `.pkg` and submits for
   review with copyright/IDFA=none/export-compliance/content-rights set, `automatic_release`.
   *(Uses `submit_binary`, NOT the plain `submit` lane — the latter crashes on a brand-new
   app, fastlane #20538. This is the first-app-safe path.)*
5. **Attach the demo video** — `scripts/submit-appstore.sh video`
   (`appStoreReviewAttachments` API): `docs/app-store/appstore-demo.mov`.

**The App Privacy pause (B)** — App Store Connect → Marlin → **App Store → App Privacy**
→ answer **"Data Not Collected"** → **Publish** (top-right). Persists across versions.
*Skipping it fails submission: "You must have published answers to your app's data usages."*

**Resuming a single stage** if `ship-it.sh` stopped on an error:
- build still processing at submit time → `(cd fastlane && fastlane mac submit_only)`
- re-attach the video → `scripts/submit-appstore.sh video`
- rebuild only → `scripts/build-appstore.sh`

---

## Step 4 — AFTER APPROVAL (do NOT do before)

**Tag v1.0.0.** The version tag is a promise that this exact state shipped, so it is
the LAST act, gated on Apple's approval — never cut before. When approved:
```
cd ~/repositories/jschwefel-workshop/marlin
git tag v1.0.0 && git push origin v1.0.0
```

---

## Quick reference — the facts

| Field | Value |
|---|---|
| Bundle ID | `io.github.jschwefel-workshop.marlin` |
| App name | Marlin: Text & Markdown Editor |
| Version | **1.0.0** (fresh; medit's 2.10.0 is a different, abandoned app) |
| Team ID | P46UWRKPX9 (Individual enrollment — Account Holder = you, personally) |
| API key | UU57HJ85V8 (App Manager) — enough for everything EXCEPT creating certs |
| Demo video | `docs/app-store/appstore-demo.mov` |
| Notes text | `docs/app-store/REVIEW-NOTES.md` |
| Category | Developer Tools · Price: Free |
| Review contact | Jason Schwefel · +1 414 617 2510 · jason.schwefel78@gmail.com (`fastlane/metadata/review_information/`) |
| Run it | `scripts/ship-it.sh` |
