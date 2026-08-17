# medit App Store submittal — work log & handoff to the next agent

> **Historical (medit-era).** This is a dated record from when the project was named **medit** (versions ~1.x–2.x, before the 2026 rebrand to **Marlin**). It is kept verbatim — names are **not** rewritten — because rewriting a dated record makes it lie about what was true then. For current docs, see the repo root and `docs/`.


**Audience:** the next agent picking up the medit App Store submission. Everything below is a
verifiable fact: a file that exists, a value read from that file, a command whose output was
observed, or a statement the owner made. Where a state is NOT verified, it says so explicitly.
Do not treat anything here as done unless the "how to verify" holds when you run it.

Written 2026-08-13. Repo: `~/repositories/jschwefel-workshop/medit`. Current git branch when this
was written: `fix/wrapped-home-and-page-nav` (verify: `git branch --show-current`).

---

## 1. Facts about the app / account (verifiable from files)

| Fact | Value | How to verify |
|---|---|---|
| Bundle ID | `io.github.jschwefel-workshop.medit` | `grep PRODUCT_BUNDLE_IDENTIFIER App/medit.xcodeproj/project.pbxproj` (2 configs, both this value) |
| Development Team ID | `P46UWRKPX9` | `grep DEVELOPMENT_TEAM App/medit.xcodeproj/project.pbxproj` |
| MARKETING_VERSION in project | **2.10.0** (bumped 2026-08-13, both configs) | `grep MARKETING_VERSION App/medit.xcodeproj/project.pbxproj` |
| Info.plist CFBundleShortVersionString | **2.10.0** (bumped 2026-08-13) | `/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" App/Info.plist` |
| Info.plist ITSAppUsesNonExemptEncryption | `false` | `/usr/libexec/PlistBuddy -c "Print ITSAppUsesNonExemptEncryption" App/Info.plist` |
| App record name in ASC | `medit: Text & Markdown Editor` | Owner-stated + matches `fastlane/metadata/en-US/name.txt` |
| App ID / SKU in ASC | App exists; the owner stated the app record was created. **ASC live state not re-verified in this session.** | Log into ASC to confirm |

**Not verified this session:** the ASC-side state (whether the app record, agreements, or API key
are exactly as described in ASC right now). The API-key working copy exists on disk (see §4) but its
validity against ASC was NOT re-tested in this session.

---

## 2. Files that exist (verifiable: `ls`)

- `docs/app-store/APPLE-PORTAL-STEPS.md` — owner's manual steps (rewritten this session).
- `docs/app-store/AGE-RATING.md` — medit's age-rating answers (has one known discrepancy — see §5).
- `docs/app-store/_evidence-portal-item-automation.md` — field-by-field evidence log of every
  submission-surface field with disposition + source (created this session).
- `docs/app-store/LISTING.md` — listing copy (dated Aug 13 11:24; not modified this session).
- `docs/app-store/README.md`, `make-screenshots.sh`, `screenshots/` — pre-existing (Jun 19).
- `fastlane/Fastfile`, `fastlane/Deliverfile`, `fastlane/Appfile` — fastlane config.
- `fastlane/metadata/en-US/*.txt` — 9 metadata files: description, keywords, marketing_url, name,
  privacy_url, promotional_text, release_notes, subtitle, support_url.
- `App/PrivacyInfo.xcprivacy` — privacy manifest (1685 bytes).
- `PRIVACY.md` — repo-root privacy policy (3401 bytes).
- `scripts/appstore-preflight.sh` (Aug 13), `scripts/build-appstore.sh` (Jun 19),
  `scripts/ExportOptions-AppStore.plist` (Aug 8).

---

## 3. Metadata content (verifiable: `cat fastlane/metadata/en-US/<file>`)

- name.txt: `medit: Text & Markdown Editor`
- subtitle.txt: `Native code & Markdown editor`
- keywords.txt: `markdown,markdown editor,text editor,code editor,syntax highlighting,native,preview,programmer`
- privacy_url.txt: `https://github.com/jschwefel-workshop/medit/blob/main/PRIVACY.md`
- (description, promotional_text, release_notes, support_url, marketing_url also present — read them.)

---

## 4. fastlane configuration (verifiable: read the files)

**Credentials — zero setup (wired 2026-08-13):** the Fastfile resolves each `ASC_*` value from the
environment, falling back to a known on-disk default. So a lane runs with nothing exported:
- `fastlane/.env` (untracked, gitignored) holds `ASC_KEY_ID` / `ASC_ISSUER_ID` / `ASC_KEY_PATH`;
  fastlane auto-loads it.
- If `.env` is absent (e.g. an intermediate server), the Fastfile's `ASC_DEFAULTS` supply the same
  Key ID `UU57HJ85V8`, Issuer ID `c496b8e1-2e58-434c-8972-8eab97ec6db0`, and the `.p8` path.
- `asc_api_key` hard-fails if the `.p8` is missing at the resolved path.
- Both paths verified to resolve to the on-disk `.p8` (2026-08-13). The `.p8` itself never enters git.

**`fastlane/Fastfile`** — platform `:mac`, API-key auth via `app_store_connect_api_key`. Lanes:
- `metadata` — pushes metadata + version, no binary, `submit_for_review: false`.
- `screenshots` — uploads screenshots only.
- `release` — builds via `scripts/build-appstore.sh`, uploads pkg, `submit_for_review: false`.
- `submit` — builds, uploads, **`submit_for_review: true`**, `automatic_release: false`, with
  `submission_information` (`add_id_info_uses_idfa: false`, `export_compliance_uses_encryption: false`,
  `content_rights_contains_third_party_content: false`).

**`fastlane/Deliverfile`** — `primary_category("DEVELOPER_TOOLS")`; `price_tier("0")` (free);
`app_version` derived from `App/Info.plist` CFBundleShortVersionString via PlistBuddy.

**API key (working copy on disk):** `~/.appstoreconnect/private_keys/AuthKey_UU57HJ85V8.p8`
(mode 600, 257 bytes — verify: `ls -la ~/.appstoreconnect/private_keys/`). Key ID `UU57HJ85V8`,
Issuer ID `c496b8e1-2e58-434c-8972-8eab97ec6db0`, name `fastlane-appstore`, App Manager access.
Source of the ids: `~/Library/Mobile Documents/com~apple~CloudDocs/Developer/Apple/_api-keys/READ-ME-api-key-fastlane-appstore.txt`.

**NOT verified this session:** that any fastlane lane runs successfully end to end. No `fastlane`
lane was executed in this session. The `submit` lane and `submission_information` values were
written from fastlane's documented option names; they have NOT been run against ASC.

**`scripts/build-appstore.sh`** — reviewed 2026-08-13. Team ID `P46UWRKPX9` is set in
`ExportOptions-AppStore.plist` (the old `REPLACE_WITH_TEAM_ID` stop is gone). The `swift test` gate
now skips when `MEDIT_SKIP_TESTS=1` (default: gate on — `swift test` opens GUI windows / steals
focus). Still NOT run end-to-end this session: no archive/export/upload was produced. Reviewed, not
yet proven to output a valid Apple-Distribution `.pkg`.

---

## 5. Manual-vs-automated split (CORRECTED 2026-08-13 — was wrong)

**Only ONE submission item has no App Store Connect API-key path** and must be done by hand in ASC
before running `fastlane mac submit`:
1. **App Privacy** → "Data Not Collected." Source: fastlane docs
   (https://docs.fastlane.tools/uploading-app-privacy-details/) state the API key "cannot be used";
   requires Apple-ID auth. **This claim was NOT disproven — App Privacy stays manual.**

**Age Rating is AUTOMATED** (corrected — a prior version of this worklog wrongly listed it manual):
- Apple's ASC API exposes `PATCH /v1/ageRatingDeclarations/{id}`, API-key authenticated
  (https://developer.apple.com/documentation/appstoreconnectapi/ageratingdeclaration).
- fastlane issue #29795 (the prior "lacks newest descriptors" basis) is **CLOSED via PR #29804**,
  and the fix is in the **installed fastlane 2.237.0**: its `AgeRatingDeclaration` model knows every
  current descriptor and `deliver`'s `app_rating` PATCHes them with the API key. Verified by reading
  the installed gem source: `/opt/homebrew/Cellar/fastlane/2.237.0/…/deliver/lib/deliver/upload_metadata.rb`
  + `…/spaceship/…/age_rating_declaration.rb`.
- medit's answers now live in **`fastlane/metadata/rating_config.json`** (all None/false → 4+), wired
  into the `metadata` and `submit` lanes via `app_rating_config_path`. Validated by running the
  config through the installed mapping code → clean 24-attribute PATCH payload, no warnings/errors.
  (`socialMedia`/`socialMediaAgeRestricted` are forwarded verbatim even though the model doesn't
  formally map them — verified.)

Everything else — metadata, version, pricing (free), build selection, release option,
export compliance, content rights, IDFA, **and Submit for Review** — is automatable with the API
key and is handled by fastlane. Submit is NOT held back as a manual step.

The full field-by-field basis is in `_evidence-portal-item-automation.md`, each row with a source.

**Resolved (2026-08-13):** `AGE-RATING.md` "Guns or Other Weapons" was listed **Yes/No**; Apple's
reference and the installed fastlane model both make it a **None/Infrequent/Frequent** enum. Owner
decided **None**; `AGE-RATING.md` corrected. No open age-rating discrepancy remains.

**Still NOT verified (do not assume done):** no fastlane lane has been RUN end-to-end (the age-rating
mapping was validated offline against the installed gem, not against live ASC); `scripts/build-appstore.sh`
(Jun 19) not reviewed/run; ASC live state (App Privacy status, app record, API-key validity) not re-checked.

---

## 6. What is NOT done (facts about incomplete state)

- **Version bump to 2.10.0 IS done** (2026-08-13): `MARKETING_VERSION` (both configs) + Info.plist
  `CFBundleShortVersionString` = 2.10.0. Build number (`CFBundleVersion`) left at 287 — regenerated
  by `scripts/set-build-number.sh` at release; not invented here.
- **2.10.0 does not exist on GitHub yet.** Latest release/tag = v2.9.3. Making it "2.10.0 on GitHub"
  = the release itself (PR → merge → tag → signed build → publish), NOT a value swap. NOT done.
- **No fastlane lane has been run.** No metadata pushed, no age rating pushed to ASC, no build
  uploaded, no submission made. The age-rating config is validated offline only.
- **Screenshots for the App Store listing** — capture is screen-gated (takes over the display);
  the owner must be asked before any capture. Not captured this session.
- **App Privacy** in ASC — the one manual step — status in ASC not verified this session.
- **Uncommitted git changes** exist (verify: `git status`): modified `APPLE-PORTAL-STEPS.md`,
  `AGE-RATING.md`, `Deliverfile`, `Fastfile`, `App/Info.plist`, `App/medit.xcodeproj/project.pbxproj`;
  untracked `_evidence-portal-item-automation.md`, `fastlane/metadata/rating_config.json`, and this
  file. Nothing has been committed this session.

---

## 7. Owner directives that govern this work (stated by the owner, verbatim intent)

- Do everything programmatically; defer to the owner ONLY when literally unable to do it via the
  API/tooling (this explicitly included using 1Password via the `op` CLI).
- Research every point to an authoritative source; do NOT guess. Guessing is allowed only if the
  owner explicitly says so.
- The agent does not exercise judgment: research, report what the source says, bring decisions to
  the owner. "Everything / every line" means literally every line.
- Submit for Review is automated (the agent submits and owns the outcome); it must not be held back
  for the owner to click.
- One source + one version for both channels (App Store + direct download) per the publishing
  doctrine (`~/repositories/CommonPractices/CommonMind/doctrines/publishing-doctrine.md`).

---

## 8. Suggested next actions for the next agent (verify state first, then act)

Done 2026-08-13: age-rating disposition corrected to AUTO + `rating_config.json` authored/wired;
"Guns"→None; version bumped to 2.10.0. Remaining:

1. **Confirm the App Privacy manual step is published in ASC** (the one manual item). Owner action.
2. **Run `fastlane mac metadata` first** (no binary, no submit) to actually exercise the pipeline
   against live ASC — this is the untested link. It pushes metadata + the age rating; watch for the
   age-rating PATCH succeeding. Only after it's green, trust the `submit` lane.
3. **Read and test `scripts/build-appstore.sh`** (Jun 19, unreviewed) before relying on `release`/`submit`.
4. Ask the owner before capturing screenshots (screen-gated).
5. Cut the 2.10.0 release (PR → merge → tag → signed build both channels) — see the session handoff
   `~/repositories/.claude/handoffs/medit.md` for the direct-download signing pipeline.
6. Do NOT assume any lane works untested; the age-rating config is validated offline only.
