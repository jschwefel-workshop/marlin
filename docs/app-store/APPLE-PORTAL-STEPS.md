# marlin — Apple portal steps (owner-only)

Manual steps for the App Store. Everything not listed here is done by `fastlane mac submit`.

App Store Connect: https://appstoreconnect.apple.com

---

## Account setup — once per Apple account

- Apple Developer Program active (Individual — Jason M. Schwefel). Free-app terms.
- App Store Connect API key `fastlane-appstore` — Key ID `UU57HJ85V8`, App Manager, Team key.
  Working copy: `~/.appstoreconnect/private_keys/AuthKey_UU57HJ85V8.p8`. Do not generate a new one per app.

## First submission — once per app

- App ID `io.github.jschwefel-workshop.marlin` registered.
- App record `marlin: Text & Markdown Editor` (macOS) created.
- **App Privacy → "Data Not Collected":**
  1. ASC → marlin → **App Store** → **Trust & Safety → App Privacy**.
  2. **Data Collection** → **Get Started** (or **Edit**).
  3. Answer **"No, we do not collect data from this app."**
  4. **Publish**.

## Updates

Nothing. Run `fastlane mac submit`.

Exception: if Apple adds a new age-rating question not yet in `fastlane/metadata/rating_config.json`,
the submission stops on the missing field. Add the field to `rating_config.json` and re-run, or
answer it once in ASC → **General → App Information → Set Up Age Ratings**.

---

## Reference — App ID registration values

- Description (private label, ASCII only): `marlin - Mac text editor`
- Bundle ID (Explicit): `io.github.jschwefel-workshop.marlin`. App ID Prefix = Team ID `P46UWRKPX9`.
- Capabilities / App Services / Capability Requests: none enabled.
