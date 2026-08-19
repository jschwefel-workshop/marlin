# Marlin — App Store deploy

Two parts, in order: a **one-time setup** you do by hand the first time an app is ever
deployed, then the **deploy command** you run every time after. Do NOT run the deploy
command before the one-time setup is done — on a fresh app it will just stop and send you
back here.

Background and the "why" behind every step live in **`SUBMIT-NOTES.md`** (same folder).
This file is the procedure; that file is the reference.

---

## STEP 1 — one-time setup (first deploy of an app only; skip if already done)

Two things, done in one App Store Connect session. Both are website-only (no API), both
are once-per-app, both need your Apple ID login + 2FA. Do them together while you're in
there, and the deploy command in STEP 2 then runs with nothing to pause for.

**1a. Create the app record.** Open
**https://appstoreconnect.apple.com → Apps → `+` → New App** and fill in:
- **Platform:** macOS
- **Name:** Marlin: Text & Markdown Editor
- **Primary language:** English (U.S.)
- **Bundle ID:** `io.github.jschwefel-workshop.marlin` — pick it from the dropdown
  (it's already registered; the deploy script does that part via the API)
- **SKU:** Marlin
- **User Access:** Full Access

Click **Create**.

**1b. Publish App Privacy — right now, same session.** In the app you just created:
**App Store → App Privacy** → answer **"Data Not Collected"** → **Publish** (top-right) →
confirm. (This attaches to the app record, not to a version, so it's available as soon as
the record exists. Submission is rejected without it.)

Once both are done you never touch STEP 1 again for this app. Go to STEP 2.

---

## STEP 2 — deploy (every time)

```
cd /Users/jschwefel/repositories/jschwefel-workshop/marlin
scripts/ship-it.sh
```

`ship-it.sh` runs the full pipeline unattended and prints what it's doing at each stage.
With STEP 1 done, there is nothing to click — it registers the bundle id, pushes metadata
+ age rating, builds + signs, uploads, submits for review, and attaches the demo video.
It pauses once to let you confirm App Privacy is published (STEP 1b) — press Return and it
continues.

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
| 3 | App Privacy | pause to confirm it's published (done in STEP 1b) | ⚠️ once per app (STEP 1b) |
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
