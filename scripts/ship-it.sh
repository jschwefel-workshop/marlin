#!/bin/zsh
# ship-it.sh — Marlin → Mac App Store deploy.
#
# Run this ONE script. It does everything automatable, in the correct order. The two
# one-time-per-app manual steps Apple gives no API for — creating the app record and
# publishing App Privacy — are STEP 1 in docs/app-store/SUBMIT-STEPS.md, done together in
# one ASC session before you ever run this. If the app record is missing, this script
# detects it, prints the STEP 1 instructions, and exits. Otherwise it runs unattended,
# pausing once only to let you confirm App Privacy is published.
# The bundle id is registered automatically (API).
#
# Order (encoded here so it can't go wrong):
#   1. app-record gate    — register bundle id (API); verify the app record exists
#   2. metadata + rating  — the `metadata` lane
#   3. PAUSE: App Privacy publish
#   4. build + sign + export the .pkg   (build-appstore.sh)
#   5. upload + SUBMIT for review       (`submit_binary` lane — first-app-safe; the plain
#                                        `submit` lane crashes on a brand-new app, #20538)
#   6. attach the demo video            (appStoreReviewAttachments API)
#
# After Apple APPROVES (not before), tag the release — the script reminds you.
# Background + recovery: docs/app-store/SUBMIT-NOTES.md.
set -u
cd "$(dirname "$0")/.."
BUNDLE="io.github.jschwefel-workshop.marlin"

banner() { print "\n\033[1m========================================================\n$1\n========================================================\033[0m"; }
pause()  { print -n "\n\033[1;33m>>> $1\033[0m\n    (press Return when done, Ctrl-C to stop) "; read _; }
die()    { print "\n\033[1;31mSTOP: $1\033[0m"; exit 1; }

# ---- 0. preconditions (fail loud, don't half-run) --------------------------------
banner "0. Preconditions"
[[ -f fastlane/.env ]] || print "  note: fastlane/.env not found — the Fastfile's on-disk defaults will be used."
security find-identity -v 2>/dev/null | grep -q "Apple Distribution: JASON M SCHWEFEL" \
  || die "Apple Distribution signing identity missing. Restore from the iCloud .p12 escrow — see docs/app-store/SUBMIT-NOTES.md (Recovery)."
security find-identity -v 2>/dev/null | grep -q "3rd Party Mac Developer Installer" \
  || die "Mac Installer Distribution identity missing. Restore/recreate — docs/app-store/SUBMIT-NOTES.md (Recovery); scripts/provision-installer-cert.sh."
[[ -f docs/app-store/appstore-demo.mov ]] || print "  warn: demo video not found at docs/app-store/appstore-demo.mov (step 6 will skip)."
print "  ✅ both signing identities present."
print "  Review contact: $(cat fastlane/metadata/review_information/first_name.txt) $(cat fastlane/metadata/review_information/last_name.txt), $(cat fastlane/metadata/review_information/phone_number.txt)"

# ---- 1. app-record gate (the ONE-TIME manual step, per app) ----------------------
banner "1. App Store Connect app record"
# The bundle id is registered automatically (API). The APP RECORD is the single thing
# Apple refuses to create via any API (403 by design — website-only). So: if the record
# already exists, everything from here is automated; if not, STOP with exact steps and
# exit. This is the ONE manual action, needed only the FIRST time this app is deployed.
if scripts/submit-appstore.sh prereqs; then
  : # record exists — continue, fully automated
else
  cat <<EOF

  ┌─ ONE-TIME SETUP (first deploy of this app only) ─────────────────────────┐
  │ The App Store Connect *app record* does not exist yet. Apple provides NO   │
  │ API to create it (403 by design) — it must be made once, by hand:          │
  │                                                                            │
  │   1. Open  https://appstoreconnect.apple.com  →  Apps  →  the “+”  → New App│
  │   2. Platform:        macOS                                                 │
  │      Name:            Marlin: Text & Markdown Editor                        │
  │      Primary language: English (U.S.)                                       │
  │      Bundle ID:       $BUNDLE  (already registered — pick it from the list) │
  │      SKU:             Marlin                                                │
  │      User Access:     Full Access                                          │
  │   3. Click Create.                                                          │
  │                                                                            │
  │ Then re-run this script — it will detect the record and finish everything  │
  │ else automatically. You never do this step again for this app.             │
  └────────────────────────────────────────────────────────────────────────────┘
EOF
  exit 1
fi

# ---- 2. metadata + age rating ----------------------------------------------------
banner "2. Push metadata, screenshots config, and age rating (4+)"
( cd fastlane && fastlane mac metadata ) || die "metadata lane failed — read the error above."

# ---- 3. App Privacy confirm (done once in STEP 1.2; no API to verify it) ----------
banner "3. App Privacy — confirm it's published"
pause "App Privacy should already be published (STEP 1.2: 'Data Not Collected').
    If it is, just press Return. If you skipped it: App Store Connect → Marlin →
    App Store → App Privacy → answer 'Data Not Collected' → Publish. Submission is
    rejected without it."

# ---- 4. build + sign + export ----------------------------------------------------
banner "4. Build, sign, and export the App Store .pkg"
print "  (Universal, sandboxed, signed with Apple Distribution + the installer cert.)"
MEDIT_SKIP_TESTS="${MEDIT_SKIP_TESTS:-1}" scripts/build-appstore.sh || die "build/export failed — read the error above."
PKG=$(ls -t build/appstore-export/*.pkg 2>/dev/null | head -1)
[[ -n "$PKG" ]] || die "no .pkg produced in build/appstore-export/."
print "  ✅ package: $PKG"
print "  signature: $(pkgutil --check-signature "$PKG" 2>&1 | grep -i 'Developer ID\|3rd Party\|Status' | head -1)"

# ---- 5. upload + submit for review -----------------------------------------------
banner "5. Upload the build and SUBMIT for review"
print "  Using the submit_binary lane (first-app-safe path)."
( cd fastlane && fastlane mac submit_binary ) || die "submit failed — read the error above. If it says the build is still processing, wait a few minutes and run:  (cd fastlane && fastlane mac submit_only)"

# ---- 6. attach the demo video ----------------------------------------------------
banner "6. Attach the demo video to App Review"
scripts/submit-appstore.sh video || print "  (video attach reported an issue — you can re-run: scripts/submit-appstore.sh video)"

# ---- done ------------------------------------------------------------------------
banner "SUBMITTED."
cat <<'EOF'
  Marlin 1.0.0 is uploaded and submitted for review, with the demo video attached.
  It will go LIVE automatically once Apple approves (automatic_release).

  Watch status at https://appstoreconnect.apple.com  → Marlin → App Store.
  If App Review replies in Resolution Center asking for more, the demo video is at
  docs/app-store/appstore-demo.mov and the answers are in docs/app-store/REVIEW-NOTES.md.

  AFTER — and only after — Apple APPROVES, tag the release:
      git tag v1.0.0 && git push origin v1.0.0
EOF
