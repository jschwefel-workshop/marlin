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

---

## Step 0 — one-time prerequisites (do these first, by hand)

**0a. API credentials — DONE.** `fastlane/.env` copied from medit (App-Manager key
UU57HJ85V8, issuer, `.p8` at `~/.appstoreconnect/private_keys/AuthKey_UU57HJ85V8.p8`).
`submit-appstore.sh check` confirms it.

**0b. Register the bundle id** (portal): developer.apple.com → Certificates, IDs &
Profiles → Identifiers → **+** → App IDs → App → description "Marlin",
bundle id `io.github.jschwefel-workshop.marlin`. *(Or let `produce` in Step 1 create
it — check the portal after.)*

**0c. Signing certs — status (verified on this system):**
- **Apple Distribution** (signs the app): ✅ already in the keychain (team P46UWRKPX9).
- **Mac Installer Distribution** (signs the App Store `.pkg` installer): ❌ NOT on the
  system, NOT in 1Password/escrow (the "all four" escrow has Apple Development,
  Developer ID Application, Developer ID Installer, Apple Distribution — not this one).
  **Creating it requires an Admin ASC key** (App-Manager cannot), exactly as medit hit.
  **The step (yours):** ASC → Users and Access → Integrations → generate a *temporary
  Admin* key → then `scripts/build-appstore.sh` self-provisions the installer cert via
  `xcodebuild -allowProvisioningUpdates` + the Admin key (this is how medit signed
  build 323) → **revoke the temporary Admin key.** Publishing Doctrine §4a.0.

  *This is the ONE genuinely manual, Admin-gated step. Everything else is scripted.*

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
