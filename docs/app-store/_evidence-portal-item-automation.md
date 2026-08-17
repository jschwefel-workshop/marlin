# Evidence log — EVERY field of the App Store submission surface: manual vs. automatable

> **Historical (medit-era).** This is a dated record from when the project was named **medit** (versions ~1.x–2.x, before the 2026 rebrand to **Marlin**). It is kept verbatim — names are **not** rewritten — because rewriting a dated record makes it lie about what was true then. For current docs, see the repo root and `docs/`.


**Purpose:** NOT a deliverable. This is the verifiable audit trail behind the manual-vs-automated
split. It enumerates **every individual selectable field on every page** of the medit App Store
submission surface, each with its own disposition and source, so every call can be checked against
its source instead of taken on trust.

**Researched 2026-08-13** against the sources below. "API key" = our account-wide App Store Connect
API key `UU57HJ85V8` (fastlane `app_store_connect_api_key`). "Apple-ID auth" = username/password +
2FA (which we do not want to reintroduce). "medit answer" = the value for this specific app.

### Sources (cited by short name)
- **[deliver-opts]** fastlane `upload_to_app_store` options — https://docs.fastlane.tools/actions/upload_to_app_store/
- **[privacy-doc]** fastlane "Uploading App Privacy Details" — https://docs.fastlane.tools/uploading-app-privacy-details/
- **[privacy-tax]** Apple "App privacy details" data taxonomy — https://developer.apple.com/app-store/app-privacy-details/
- **[rating-ref]** Apple "Age ratings values and definitions" — https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions
- **[rating-json]** fastlane example rating config (master) — https://github.com/fastlane/fastlane/blob/master/deliver/assets/example_rating_config.json
- **[fl-29795]** fastlane issue #29795 (fastlane lacks Apple's newest rating descriptors) — https://github.com/fastlane/fastlane/issues/29795
- **[apple-rating-news]** Apple Developer News, updated age ratings mandatory Jan 31 2026 — https://developer.apple.com/news/?id=ks775ehf
- **[submission-info]** fastlane `submission_information` usage — https://github.com/fastlane/fastlane/issues/16674
- **[appinfo-2026]** App Store Connect App Information fields (2026) — https://www.mobileaction.co/blog/how-to-use-app-store-connect/
- **[review-info-2026]** App Review Information + phased release fields (2026) — https://developer.apple.com/help/app-store-connect/release-notes/ and https://premiumappdeveloper.com/how-to-submit-your-app-to-the-app-store/
- **[asc-api-agerating]** Apple ASC API — AgeRatingDeclaration + `PATCH /v1/ageRatingDeclarations/{id}` — https://developer.apple.com/documentation/appstoreconnectapi/ageratingdeclaration and https://developer.apple.com/documentation/appstoreconnectapi/patch-v1-ageratingdeclarations-_id_
- **[fl-2237-source]** Installed fastlane 2.237.0 source (this machine) — `/opt/homebrew/Cellar/fastlane/2.237.0/libexec/gems/fastlane-2.237.0/deliver/lib/deliver/upload_metadata.rb` (`app_rating`) + `…/spaceship/lib/spaceship/connect_api/models/age_rating_declaration.rb`. #29795 fixed via PR #29804.

### Disposition legend
- **AUTO** = fastlane sets it with the API key.
- **AUTO-DEFAULT** = correct without any action (Apple's default already matches medit).
- **MANUAL** = no working API-key path; owner does it by hand.
- **PRE-ANSWERED** = answered upstream (Info.plist / project config) so the portal doesn't ask.
- **N/A** = field exists but does not apply to medit and needs no value.

### ✅ Corrections applied (2026-08-13 verification pass)
1. **Age Rating disposition was WRONG: it is AUTO, not MANUAL.** The prior basis (fastlane issue
   #29795 "lacks newest descriptors") no longer holds: **#29795 is CLOSED via PR #29804**, and the
   fix ships in the **installed fastlane 2.237.0**, whose `AgeRatingDeclaration` model knows every
   current descriptor. Apple's ASC API (`PATCH /v1/ageRatingDeclarations/{id}`) is API-key writable.
   Verified by reading the installed gem source and by running medit's `rating_config.json` through
   the installed mapping code (clean 24-attribute PATCH, no warnings/errors). Page 6 below is
   rewritten to AUTO.
2. **"Guns or Other Weapons" is a frequency enum** (`NONE/INFREQUENT_OR_MILD/FREQUENT_OR_INTENSE`)
   per [rating-ref] AND per the installed model — NOT Yes/No. `AGE-RATING.md` corrected to **None**
   (owner decision recorded 2026-08-13).

---

# PAGE 1 — App Information (General → App Information)
Per-app, mostly localizable. Source [appinfo-2026], [deliver-opts].

| # | Field | medit value | Disposition | Source / quote |
|---|---|---|---|---|
| 1.1 | Name (localizable) | `medit: Text & Markdown Editor` | AUTO | [deliver-opts] `name` "The localised app name" (in `metadata/en-US/name.txt`) |
| 1.2 | Subtitle (localizable) | `Native code & Markdown editor` | AUTO | [deliver-opts] `subtitle` "The localised app subtitle" |
| 1.3 | Privacy Policy URL | repo PRIVACY.md URL | AUTO | [deliver-opts] `privacy_url` "Localised privacy url" (metadata field — NOT the App Privacy questionnaire) |
| 1.4 | Category — Primary | `DEVELOPER_TOOLS` | AUTO | [deliver-opts] `primary_category` "The english name of the primary category" |
| 1.5 | Category — Secondary | none | AUTO-DEFAULT | [deliver-opts] `secondary_category` exists; left unset (optional) |
| 1.6 | Content Rights (does app contain third-party content) | No | AUTO | [submission-info] `content_rights_contains_third_party_content: false` |
| 1.7 | License Agreement (use Apple's standard EULA) | Apple standard | AUTO-DEFAULT | Apple default EULA applies unless a custom one is uploaded; medit uses standard → no action |
| 1.8 | Age Rating | 4+ | **AUTO** | see Page 6 — `PATCH /v1/ageRatingDeclarations/{id}` via API key; pushed from `fastlane/metadata/rating_config.json` |
| 1.9 | Medical Device Declaration (new 2026) | Not a medical device | AUTO-DEFAULT | [appinfo-2026] new 2026 field; medit is not a regulated medical device → default (none) |
| 1.10 | Localizations (other languages) | en-US only | AUTO-DEFAULT | Only en-US metadata provided; no other locales declared |

---

# PAGE 2 — Pricing and Availability (Monetization → Pricing and Availability)

| # | Field | medit value | Disposition | Source / quote |
|---|---|---|---|---|
| 2.1 | Price (base tier) | Free (tier 0) | AUTO | [deliver-opts] `price_tier` "The price tier of this application"; set `price_tier("0")` in Deliverfile |
| 2.2 | Availability (territories) | All countries/regions | AUTO-DEFAULT | Free tier defaults to all territories; deliver exposes no availability-list option → default is correct; only *trimming* would be manual, and medit trims nothing |
| 2.3 | Pre-Orders | Off | AUTO-DEFAULT | Not enabled; default off |
| 2.4 | In-App Purchases | None | AUTO-DEFAULT | medit has no IAP |
| 2.5 | Distribution methods (public/custom/unlisted) | Public App Store | AUTO-DEFAULT | Standard public distribution; default |

---

# PAGE 3 — App Privacy (Trust & Safety → App Privacy)
**Top-level question:** "Does your app collect user data?" → medit = **No** → **no data-type
disclosures required** ([privacy-tax]: "If No: No further privacy disclosures are required").
So every data type below is answered implicitly by the single "No" and none are individually filled.

- **Disposition for the whole page: MANUAL.** [privacy-doc], verbatim: "the App Store Connect API
  Key **cannot** be used at this time"; requires an Apple ID with owner/admin. medit answers "No,
  we do not collect data" → the **Data Not Collected** label; Publish.

The full data taxonomy is listed here for completeness (each is answered "not collected" by the
single No — none are toggled individually for medit). Source [privacy-tax]:

- **Contact Info:** Name; Email Address; Phone Number; Physical Address; Other User Contact Info
- **Health & Fitness:** Health; Fitness
- **Financial Info:** Payment Info; Credit Info; Other Financial Info
- **Location:** Precise Location; Coarse Location
- **Sensitive Info:** Sensitive Info
- **Contacts:** Contacts
- **User Content:** Emails or Text Messages; Photos or Videos; Audio Data; Gameplay Content; Customer Support; Other User Content
- **Browsing History:** Browsing History; Search History
- **Identifiers:** User ID; Device ID
- **Purchases:** Purchase History
- **Usage Data:** Product Interaction; Advertising Data; Other Usage Data
- **Diagnostics:** Crash Data; Performance Data; Other Diagnostic Data
- **Surroundings:** Environment Scanning
- **Body:** Hands; Head
- **Other Data:** Other Data Types
- **Per-type dimensions (only if collected):** Purposes (Third-Party Advertising; Developer's
  Advertising or Marketing; Analytics; Product Personalization; App Functionality; Other Purposes);
  Data Linked to User? (yes/no); Tracking? (yes/no). **All N/A for medit — nothing collected.**

---

# PAGE 4 — Version page: Version Information / metadata
Per-version fields on the "x.y.z Prepare for Submission" page.

| # | Field | medit value | Disposition | Source / quote |
|---|---|---|---|---|
| 4.1 | Version number | from Info.plist | AUTO | [deliver-opts] `app_version` "usually automatically detected" (Deliverfile derives from CFBundleShortVersionString) |
| 4.2 | Description (localizable) | metadata/description.txt | AUTO | [deliver-opts] `description` "The localised app description" |
| 4.3 | Keywords (localizable, 100 char) | metadata/keywords.txt | AUTO | [deliver-opts] `keywords` "An array of localised keywords" |
| 4.4 | Promotional Text (localizable) | metadata/promotional_text.txt | AUTO | [deliver-opts] `promotional_text` "localised promotional texts" |
| 4.5 | What's New / Release Notes (localizable) | metadata/release_notes.txt | AUTO | [deliver-opts] `release_notes` "Localised release notes for this version" |
| 4.6 | Support URL (localizable) | metadata/*_url | AUTO | [deliver-opts] `support_url` "Localised support url" |
| 4.7 | Marketing URL (localizable) | metadata/*_url | AUTO | [deliver-opts] `marketing_url` "Localised marketing url" |
| 4.8 | Screenshots (per display size) | captured set | AUTO (upload); capture screen-gated | [deliver-opts] `overwrite_screenshots` "Clear all previously uploaded screenshots before uploading the new ones"; capture takes over the screen → agent asks first |
| 4.9 | App Preview (video) | none | AUTO-DEFAULT | Optional; none provided |
| 4.10 | Promotional artwork / custom event | none | AUTO-DEFAULT | Not used |

---

# PAGE 5 — Version page: Build

| # | Field | medit value | Disposition | Source / quote |
|---|---|---|---|---|
| 5.1 | Build selection (attach processed build) | the uploaded build | AUTO | [deliver-opts] `build_number` "the given build number (already uploaded to iTC) will be used instead of the current built one" |
| 5.2 | Export Compliance — uses encryption? | No (exempt) | PRE-ANSWERED | Info.plist `ITSAppUsesNonExemptEncryption=false` → ASC does not ask; also [submission-info] `export_compliance_uses_encryption: false` |

---

# PAGE 6 — Age Rating (General → App Information → Set Up Age Ratings)
**Whole-page disposition: AUTO** (corrected 2026-08-13; was wrongly MANUAL). Apple's updated
questionnaire became mandatory for submission after **Jan 31 2026** ([apple-rating-news]), and it
**is** driveable by the App Store Connect API key: `PATCH /v1/ageRatingDeclarations/{id}`
([Apple ASC API — AgeRatingDeclaration]). fastlane issue [fl-29795] (the prior "fastlane lacks the
newest descriptors" basis) is **CLOSED via PR #29804**, and the fix is present in the **installed
fastlane 2.237.0**: its `Spaceship::ConnectAPI::AgeRatingDeclaration` models every current descriptor
and `deliver`'s `app_rating` PATCHes them with the API key. medit's answers live in
`fastlane/metadata/rating_config.json` and were validated through the installed mapping code
(clean 24-attribute payload). Every line below is now AUTO; source of the descriptor list = Apple
[rating-ref]; "in FL?" = whether fastlane's [rating-json] exposes that key.

### In-App Controls
| Descriptor | Scale [rating-ref] | medit answer | In FL? [rating-json] |
|---|---|---|---|
| Parental Controls | Yes/No | No | yes (`parentalControls`) |
| Age Assurance | Yes/No | No | yes (`ageAssurance`) |

### Capabilities
| Descriptor | Scale | medit answer | In FL? |
|---|---|---|---|
| Unrestricted Web Access | Yes/No | **No** (medit opens links in the system browser; it is not a browser) | yes (`unrestrictedWebAccess`) |
| User-Generated Content | Yes/No | No | yes (`userGeneratedContent`) |
| Social Media | Yes/No | No | yes (`socialMedia`) |
| Social Media Disabled for Users Under 13 | Yes/No | No | yes (`socialMediaAgeRestricted`) |
| Messaging and Chat | Yes/No | No | yes (`messagingAndChat`) |
| Advertising | Yes/No | No | yes (`advertising`) |

### Mature Themes
| Descriptor | Scale | medit answer | In FL? |
|---|---|---|---|
| Profanity or Crude Humor | None/Infrequent/Frequent | None | yes (`profanityOrCrudeHumor`) |
| Horror/Fear Themes | None/Infrequent/Frequent | None | yes (`horrorOrFearThemes`) |
| Alcohol, Tobacco, or Drug Use or References | None/Infrequent/Frequent | None | yes (`alcoholTobaccoOrDrugUseOrReferences`) |

### Medical or Wellness
| Descriptor | Scale | medit answer | In FL? |
|---|---|---|---|
| Medical or Treatment Information | None/Infrequent/Frequent | None | yes (`medicalOrTreatmentInformation`) |
| Health or Wellness Topics | Yes/No | No | yes (`healthOrWellnessTopics`) |

### Sexuality or Nudity
| Descriptor | Scale | medit answer | In FL? |
|---|---|---|---|
| Mature or Suggestive Themes | None/Infrequent/Frequent | None | yes (`matureOrSuggestiveThemes`) |
| Sexual Content or Nudity | None/Infrequent/Frequent | None | yes (`sexualContentOrNudity`) |
| Graphic Sexual Content and Nudity | None/Infrequent/Frequent | None | yes (`sexualContentGraphicAndNudity`) |

### Violence
| Descriptor | Scale | medit answer | In FL? |
|---|---|---|---|
| Cartoon or Fantasy Violence | None/Infrequent/Frequent | None | yes (`violenceCartoonOrFantasy`) |
| Realistic Violence | None/Infrequent/Frequent | None | yes (`violenceRealistic`) |
| Prolonged Graphic or Sadistic Realistic Violence | None/Infrequent/Frequent | None | yes (`violenceRealisticProlongedGraphicOrSadistic`) |
| Guns or Other Weapons | None/Infrequent/Frequent per [rating-ref] (AGE-RATING.md corrected to None 2026-08-13) | None | yes (`gunsOrOtherWeapons`) |

### Chance-Based Activities
| Descriptor | Scale | medit answer | In FL? |
|---|---|---|---|
| Gambling | Yes/No | No | yes (`gambling`) |
| Simulated Gambling | None/Infrequent/Frequent | None | yes (`gamblingSimulated`) |
| Contests | None/Infrequent/Frequent | None | yes (`contests`) |
| Loot Boxes | Yes/No | No | yes (`lootBox`) |

### Additional Information / Overrides (final step)
| Field | medit answer | In FL? |
|---|---|---|
| Age Rating Override (raise rating) | None | yes (`ageRatingOverrideV2`) |
| Korea Age Rating Override | None | yes (`koreaAgeRatingOverride`) |
| Made for Kids (Kids Age Band) | Not selected | yes (`kidsAgeBand`) |
| Developer Age Rating Info URL | blank | yes (`developerAgeRatingInfoUrl`) |
| **Calculated result** | **4+** | — |

**Note on the newest descriptors (`socialMedia`, `socialMediaAgeRestricted`):** the installed
fastlane 2.237.0 model does NOT formally map these two keys, but `deliver`'s `app_rating` passes an
unmapped key through `map_key_from_itc` unchanged, and `reverse_attr_mapping` forwards an unmapped
key unchanged — so a `socialMedia`/`socialMediaAgeRestricted` entry in `rating_config.json` reaches
Apple's API verbatim (verified by running the config through the installed mapping code). medit sets
both `false`. This is the correct answer and future-proofs Apple's separate social-media declaration
(announced for Sept 2026 enforcement per a secondary source; not in Apple's [apple-rating-news] item,
which is the Jan 31 2026 age-rating deadline only).

---

# PAGE 7 — Version page: App Review Information
Source [review-info-2026].

| # | Field | medit value | Disposition | Notes |
|---|---|---|---|---|
| 7.1 | Sign-In required? | No | AUTO-DEFAULT | medit needs no account; default (unchecked) |
| 7.2 | Demo account (username/password) | none | N/A | Only needed if sign-in required |
| 7.3 | Contact — First/Last name, phone, email | owner contact | MANUAL (verify) | Persists across versions; owner confirms it is current. Not driven by our lanes. |
| 7.4 | Review Notes | optional note | AUTO-DEFAULT / optional | deliver metadata can carry review notes; none required for a plain editor |
| 7.5 | Attachment | none | AUTO-DEFAULT | Optional; none |

---

# PAGE 8 — Version page: App Store Version Release + Submission

| # | Field | medit value | Disposition | Source / quote |
|---|---|---|---|---|
| 8.1 | Release option: Manually / Automatically / Scheduled | **Automatically after approval** | AUTO | [deliver-opts] `automatic_release: true` → the version goes live automatically once Apple approves (releaseType AFTER_APPROVAL); no separate Release click |
| 8.2 | Phased Release (7-day rollout) | off (default) | AUTO-DEFAULT | [deliver-opts] `phased_release` "Enable the phased release feature of iTC"; not enabled |
| 8.3 | Content Rights declaration (at submit) | No third-party content | AUTO | [submission-info] `content_rights_contains_third_party_content: false` |
| 8.4 | Export Compliance (at submit) | No non-exempt encryption | PRE-ANSWERED | Info.plist flag; [submission-info] `export_compliance_uses_encryption: false` |
| 8.5 | Advertising Identifier (IDFA) | Does not use IDFA | AUTO | [submission-info] `add_id_info_uses_idfa: false` |
| 8.6 | **Submit for Review** (the final button) | agent submits | **AUTO** | [deliver-opts] `submit_for_review` "Submit the new version for Review after uploading everything"; `fastlane mac submit` sets it `true`.  The agent submits and owns the outcome. |

---

# APP ID REGISTRATION (developer.apple.com → Certificates, IDs & Profiles)
One-time, already done. Kept for completeness.

| Field | medit value | Disposition | Notes |
|---|---|---|---|
| Description (ASCII label) | `medit - Mac text editor` | DONE (manual, one-time) | ASCII only; rejects `@ & * "` and typographic dashes |
| Bundle ID (Explicit) | `io.github.jschwefel-workshop.medit` | DONE | App ID Prefix = Team ID `P46UWRKPX9` |
| Capabilities | none enabled | DONE | App Sandbox appears in the macOS list but is entitlement-driven (leave off); In-App Purchase auto-enables, harmless |
| App Services | none | DONE | Nothing enabled |
| Capability Requests | none | DONE | Nothing requested |

---

# SUMMARY OF DISPOSITIONS
- **MANUAL (owner, no API-key path):** App Privacy questionnaire (Page 3) — the ONLY genuine manual
  step. App Review contact verification (7.3) is a one-time confirm-it's-current, not a per-submit step.
- **AUTO (fastlane + API key):** **Age Rating (Page 6, every descriptor via
  `rating_config.json` → PATCH)**, name, subtitle, privacy URL, category, description, keywords,
  promo text, release notes, support/marketing URLs, version, screenshot upload, price (free), build
  selection, release option (manual-release), content rights, IDFA declaration, **and Submit for
  Review (8.6)** — the full submission is automated; the agent owns the result.
- **AUTO-DEFAULT / PRE-ANSWERED / N/A:** secondary category, license agreement, medical-device
  declaration, availability, pre-orders, IAP, distribution method, app preview, sign-in/demo,
  review notes, attachment, phased release, export compliance.

**Open items needing owner decision:** none outstanding on age rating (resolved 2026-08-13:
disposition AUTO; Guns→None). Remaining unverified state (ASC live status, no lane run end-to-end,
`build-appstore.sh` unreviewed) is tracked in `APP-STORE-WORKLOG.md`, not an owner decision.
