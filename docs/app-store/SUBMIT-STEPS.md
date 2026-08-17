# Marlin — App Store submission, step by step

Marlin is a **brand-new app** (new bundle id `io.github.jschwefel-workshop.marlin`),
submitted fresh at **1.0.0**. medit's rejected 2.10.0 submission is abandoned and
unrelated. This is the first submission of a new app, so expect the Guideline 2.1
"Information Needed" flow (Notes + the demo video) — everything for it is prepared.

**What is scriptable vs. not** (verified this session, not from memory):
- **Scriptable** (App Store Connect API via your App-Manager key): create the app
  record, metadata, pricing, age rating, copyright, review contact + Notes, upload
  the build, submit for review. → `scripts/submit-appstore.sh` (below) drives these.
- **Also scriptable (verified against the live API this session):**
  - **Attach the demo video** — the `appStoreReviewAttachments` API exists and works
    with the App-Manager key: POST create (`fileName` + `fileSize` + the
    `appStoreReviewDetail` relationship) → PUT the bytes to the returned
    `uploadOperations` URL → PATCH `uploaded:true` + md5. `submit-appstore.sh video`
    does this. *(We never tried it during the medit rejection — it turns out to be
    fully automatable.)*
  - **Signing certs already EXIST** — no Admin key, no origination needed. The team's
    Apple Distribution cert is already in the keychain; the Mac Installer Distribution
    cert is escrowed in 1Password ("Apple identities (.p12) escrow — all four,
    P46UWRKPX9"). Import it into the keychain (Step 0c) — that's all.
- **NOT scriptable — genuinely manual, once:**
  1. **Register the bundle id** on the Developer portal (if `produce` doesn't auto-create it).
  2. **App Privacy → Publish** — no API exists; portal-only, once per app.

**Signing certs — current status (resolved 2026-08-17):** ALL required certs are in
the login keychain and escrowed. Nothing to create for a normal submission. See Step 0c
for the recovery path if a cert is ever lost.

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

**Upload** — either lane below (both use the App-Manager key):
```
xcrun altool --upload-app -f build/appstore-export/*.pkg -t macos \
  --apiKey UU57HJ85V8 --apiIssuer c496b8e1-2e58-434c-8972-8eab97ec6db0
# or: fastlane mac submit  (Step 1 #8 wraps this + submits for review)
```

Everything from here (create record, metadata, submit, attach video) is Step 1.

---

## Step 1 — create the app record + push everything (SCRIPTED)

Run: `scripts/submit-appstore.sh`  (walks these, pausing where a manual step is due)

It performs, via the API:
1. **Create the ASC app record** — name "Marlin: Text & Markdown Editor", primary
   language en-US, bundle id, SKU "Marlin", DEVELOPER_TOOLS category.
2. **Pricing** — Free (must be set explicitly; a new app has none and it blocks submit).
3. **Metadata** (en-US) from `fastlane/metadata/` — description, keywords, subtitle,
   promo text, release notes, URLs; **10 screenshots**.
4. **Age rating** — 4+ (from `fastlane/metadata/rating_config.json`).
5. **Copyright**, content rights, IDFA=none, export compliance.
6. **App Review contact** — Jason Schwefel, phone with country code.
7. **App Review Notes** — the items 2-7 answers from `REVIEW-NOTES.md` (a first
   submission needs these or it draws a 2.1 rejection).
8. **Build**: `scripts/build-appstore.sh` → the `.pkg` (App-Store-signed, upload-only;
   Gatekeeper rejects it locally — never install it to test). Uploads it.
9. **Release option** — automatic after approval.

---

## Step 2 — the manual gates (portal, by hand)

**2a. App Privacy** → App Store Connect → Marlin → **App Store → Trust & Safety →
App Privacy** → answer **"Data Not Collected"** → **Publish** (top-right). Persists
across versions. *Skipping this fails submission: "You must have published answers to
your app's data usages."*

**2b. Attach the demo video** to App Review Information (or, after a 2.1 rejection, as
a Resolution Center reply). File: **`docs/app-store/appstore-demo.mov`** (2.6 min,
launch-first, Marlin-branded, core-feature flow — already verified).

---

## Step 3 — submit for review (SCRIPTED, in Step 1's script or standalone)

`fastlane mac submit` (or the script's final stage) does **Submit for Review** with
`automatic_release: true`. Once Apple approves, Marlin goes live on its own.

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
