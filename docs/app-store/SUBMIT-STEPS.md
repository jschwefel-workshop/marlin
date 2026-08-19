# Marlin — App Store deploy

Two parts, in order: a **one-time setup** you do by hand the first time an app is ever
deployed, then the **deploy command** you run every time after. Do NOT run the deploy
command before the one-time setup is done — on a fresh app it will just stop and send you
back here.

Background and the "why" behind every step live in **`SUBMIT-NOTES.md`** (same folder).
This file is the procedure; that file is the reference.

---

## STEP 1 — one-time setup (first deploy of an app only; skip if already done)

**Create the App Store Connect app record.** This is the single thing Apple provides no
API for — it returns `403` for any programmatic attempt, by design (app records are
website-only). It needs your Apple ID login + 2FA, so it can't be scripted. You do it
once per app and never again.

1. Open **https://appstoreconnect.apple.com → Apps → `+` → New App**
2. Fill in:
   - **Platform:** macOS
   - **Name:** Marlin: Text & Markdown Editor
   - **Primary language:** English (U.S.)
   - **Bundle ID:** `io.github.jschwefel-workshop.marlin` — pick it from the dropdown
     (it's already registered; the deploy script does that part via the API)
   - **SKU:** Marlin
   - **User Access:** Full Access
3. Click **Create**.

*(One more one-time-per-app item — App Privacy "Data Not Collected" — the deploy command
pauses for it in STEP 2 and tells you exactly what to click. You can also do it now in the
same session: ASC → the app → App Store → App Privacy → answer → Publish.)*

Once the app record exists, you never touch STEP 1 again for this app. Go to STEP 2.

---

## STEP 2 — deploy (every time)

```
cd /Users/jschwefel/repositories/jschwefel-workshop/marlin
scripts/ship-it.sh
```

`ship-it.sh` runs the full pipeline and prints what it's doing at each stage. It stops
only for **App Privacy** (STEP 1's second item) if you haven't published it yet — it tells
you exactly what to click, you do it, press Return, and it continues.

Everything else — bundle-id registration, metadata, age rating, screenshots, build,
signing, upload, submit for review, and attaching the demo video — is automated.

If the app record doesn't exist yet (STEP 1 not done), the script detects it, prints the
STEP 1 instructions, and exits — nothing half-run. Do STEP 1, re-run.

**After Apple APPROVES (not before):**
```
git tag v1.0.0 && git push origin v1.0.0
```

---

## What the script does, stage by stage

Each stage is a proven lane/script. This list lets you read or resume one stage if a run
stops on an error.

| # | Stage | What runs | Automated? |
|---|-------|-----------|:----------:|
| 0 | Preconditions | signing identities present, `.env`, metadata, demo video | ✅ |
| 1 | App record | register bundle id (API) + verify app record exists | ✅ / ⚠️ first-time-only manual |
| 2 | Metadata + age rating | `fastlane mac metadata` (description, keywords, screenshots, 4+, review contact) | ✅ |
| 3 | App Privacy | pause → publish "Data Not Collected" in ASC | ⚠️ once per app |
| 4 | Build + sign + export | `scripts/build-appstore.sh` → signed `.pkg` | ✅ |
| 5 | Upload + submit | `fastlane mac submit_binary` (first-app-safe lane) | ✅ |
| 6 | Attach demo video | `scripts/submit-appstore.sh video` (appStoreReviewAttachments API) | ✅ |

**Resume a single stage** (if `ship-it.sh` stopped on an error):
```
scripts/submit-appstore.sh check      # re-check preconditions
scripts/submit-appstore.sh appcheck   # does the app record exist yet?
(cd fastlane && fastlane mac metadata) # re-push metadata only
scripts/build-appstore.sh             # rebuild the .pkg only
(cd fastlane && fastlane mac submit_only)  # submit an already-uploaded build
scripts/submit-appstore.sh video      # re-attach the demo video
```

---

## Adapting to CI

The pipeline is already API-key-driven and non-interactive **once the app record
exists**. For CI:

- Provide the ASC API key via env (`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH`) or
  `fastlane/.env`. The key is App-Manager; it does everything except create the app
  record and set App Privacy.
- The signing identities must be in the runner's keychain (import the escrowed `.p12`s —
  see `SUBMIT-NOTES.md`).
- **The two one-time-per-app manual steps (app record, App Privacy) are done once, by a
  human, before CI ever runs.** They are not per-deploy. After they exist, `ship-it.sh`
  runs unattended: stages 2, 4, 5, 6 are the per-deploy path.
- To skip the App Privacy pause in CI (already published), the pause is harmless — it
  only waits on a Return; for a headless runner, run the individual lanes (stages 2/4/5/6)
  directly instead of the interactive `ship-it.sh` wrapper.

---

## Facts

| Field | Value |
|---|---|
| Bundle ID | `io.github.jschwefel-workshop.marlin` |
| App name | Marlin: Text & Markdown Editor |
| Version | 1.0.0 (first release) |
| Team ID | P46UWRKPX9 (Individual; Account Holder = `jschwefel@icloud.com`) |
| ASC API key | UU57HJ85V8 (App Manager) — everything except app-record creation |
| Category · Price | Developer Tools · Free |
| Review contact | Jason Schwefel · +1 414 617 2510 · jason.schwefel78@gmail.com |
| Demo video | `docs/app-store/appstore-demo.mov` |
| Deploy | `scripts/ship-it.sh` |
| Tag (after approval) | `git tag v1.0.0 && git push origin v1.0.0` |
