# Marlin — App Store deploy

The whole submission is one script. There is exactly **one** manual action, needed only
the **first time** an app is deployed (see the box below). After that, every deploy is
fully automated.

Background and the "why" behind every step live in **`SUBMIT-NOTES.md`** (same folder).
This file is the procedure; that file is the reference.

---

## Deploy

```
cd /Users/jschwefel/repositories/jschwefel-workshop/marlin
scripts/ship-it.sh
```

`ship-it.sh` runs the full pipeline and prints what it's doing at each stage. It only
ever stops for two reasons:

- **First deploy of the app** — it detects the App Store Connect *app record* doesn't
  exist yet and stops with exact instructions (the one-time box below). You do that once,
  re-run, done.
- **App Privacy** — a one-time-per-app "Data Not Collected" publish it pauses for.

Everything else — bundle-id registration, metadata, age rating, screenshots, build,
signing, upload, submit for review, and attaching the demo video — is automated.

**After Apple APPROVES (not before):**
```
git tag v1.0.0 && git push origin v1.0.0
```

---

## ⚠️ FIRST-TIME-ONLY — create the app record (once per application)

**This is the single step Apple provides no API for** — the App Store Connect *app
record*. Apple returns `403` for any API attempt to create one, by design (app records
are website-only). `ship-it.sh` detects the missing record and stops here; do this once,
then never again for this app:

1. Open **https://appstoreconnect.apple.com → Apps → `+` → New App**
2. Fill in:
   - **Platform:** macOS
   - **Name:** Marlin: Text & Markdown Editor
   - **Primary language:** English (U.S.)
   - **Bundle ID:** `io.github.jschwefel-workshop.marlin` — already registered; pick it
     from the dropdown (the script registers the bundle id for you via the API)
   - **SKU:** Marlin
   - **User Access:** Full Access
3. Click **Create**.
4. Re-run `scripts/ship-it.sh` — it detects the record and finishes automatically.

*(Requires your Apple ID login + 2FA — which is exactly why it can't be scripted.)*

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
