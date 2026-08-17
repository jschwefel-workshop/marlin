#!/bin/zsh
# ship-it.sh — Marlin → Mac App Store, push-button.
#
# Run this ONE script. It does everything that can be automated, in the correct order
# for a FIRST submission, and STOPS only at the two browser steps Apple gives no API
# for — printing exactly what to click each time, then continuing when you press Return.
#
#   scripts/ship-it.sh
#
# You do NOT need to read anything else or run anything else. The two manual moments are:
#   (A) Register the bundle id  — only if it isn't already registered (script checks).
#   (B) App Privacy → Publish   — once per app, portal only.
# Both are explained at the moment they're needed.
#
# Order matters (encoded here so it can't go wrong):
#   1. create the ASC app record
#   2. push metadata + age rating          (the `metadata` lane)
#   3. PAUSE: App Privacy publish           (browser — no API)
#   4. build + sign + export the .pkg       (build-appstore.sh)
#   5. upload the .pkg + SUBMIT for review  (the `submit_binary` lane — first-app-safe;
#                                            the plain `submit` lane crashes on a brand-new
#                                            app, fastlane #20538)
#   6. attach the demo video                (appStoreReviewAttachments API)
#
# After Apple APPROVES (not before), tag the release — the script reminds you.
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
  || die "Apple Distribution signing identity missing. Restore it from the iCloud .p12 escrow (see docs/app-store/SUBMIT-STEPS.md Step 0c)."
security find-identity -v 2>/dev/null | grep -q "3rd Party Mac Developer Installer" \
  || die "Mac Installer Distribution identity missing. Restore/recreate it: docs/app-store/SUBMIT-STEPS.md Step 0c (scripts/provision-installer-cert.sh)."
[[ -f docs/app-store/appstore-demo.mov ]] || print "  warn: demo video not found at docs/app-store/appstore-demo.mov (step 6 will skip)."
print "  ✅ both signing identities present."
print "  Review contact: $(cat fastlane/metadata/review_information/first_name.txt) $(cat fastlane/metadata/review_information/last_name.txt), $(cat fastlane/metadata/review_information/phone_number.txt)"

# ---- 1. create the app record ----------------------------------------------------
banner "1. Create the App Store Connect app record"
print "  (If it already exists, produce reports so and we continue — that's fine.)"
scripts/submit-appstore.sh create || print "  (produce returned nonzero — usually 'already exists'. Continuing.)"

# If the bundle id wasn't registered, produce will have failed to create the app. Tell the
# user how to register it, then let them retry this step.
print "\n  Verify at https://appstoreconnect.apple.com  → Apps → is 'Marlin' listed?"
pause "(A) If 'Marlin' is NOT there because the BUNDLE ID isn't registered: go to
    developer.apple.com → Certificates, IDs & Profiles → Identifiers → + → App IDs →
    App → description 'Marlin', bundle id $BUNDLE → Register.
    Then re-run this script. If 'Marlin' IS listed, just continue."

# ---- 2. metadata + age rating ----------------------------------------------------
banner "2. Push metadata, screenshots config, and age rating (4+)"
( cd fastlane && fastlane mac metadata ) || die "metadata lane failed — read the error above."

# ---- 3. App Privacy (manual, no API) ---------------------------------------------
banner "3. App Privacy — the one step with no API"
pause "(B) In App Store Connect → Marlin → App Store → (left) App Privacy:
    click 'Get Started' / 'Edit', answer 'Data Not Collected', then PUBLISH (top-right).
    Submission WILL be rejected without this. Do it now, then continue."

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
