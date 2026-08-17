#!/bin/zsh
# Marlin — App Store submission driver. Wraps the proven fastlane lanes and the
# `produce` app-record creation, and STOPS at the steps that have no API (App
# Privacy publish, the demo-video attachment, signing-cert origination) rather than
# pretending to automate them. Read docs/app-store/SUBMIT-STEPS.md alongside this.
#
# Usage:
#   scripts/submit-appstore.sh check     # preconditions only (safe, no changes)
#   scripts/submit-appstore.sh create    # create the ASC app record (once)
#   scripts/submit-appstore.sh submit    # build + upload + Submit for Review
#   scripts/submit-appstore.sh           # guided: check -> create -> pause -> submit
set -u
cd "$(dirname "$0")/.."

BUNDLE="io.github.jschwefel-workshop.marlin"
APP_NAME="Marlin: Text & Markdown Editor"
SKU="Marlin"
APPLE_ID="jason.schwefel78@gmail.com"
TEAM="P46UWRKPX9"

pause() { print -n "\n>>> $1  (press Return to continue, Ctrl-C to stop) "; read _; }

check() {
  local ok=1
  print "=== preconditions ==="
  # 0a. credentials
  if [ -f fastlane/.env ] && grep -q ASC_KEY_ID fastlane/.env; then
    print "  [ok] fastlane/.env present (ASC_* credentials)"
  else
    print "  [MISSING] fastlane/.env — restore it (Step 0a in SUBMIT-STEPS.md):"
    print "            cp ../medit/fastlane/.env fastlane/.env"
    ok=0
  fi
  # the .p8 key exists
  local kp; kp=$(grep ASC_KEY_PATH fastlane/.env 2>/dev/null | sed 's/.*=//' | tr -d '"')
  kp="${kp/#\~/$HOME}"
  [ -n "$kp" ] && [ -f "$kp" ] && print "  [ok] ASC .p8 key present" || { print "  [MISSING] ASC .p8 at: $kp"; ok=0; }
  # metadata present
  [ -d fastlane/metadata/en-US ] && print "  [ok] metadata/en-US present" || { print "  [MISSING] fastlane/metadata/en-US"; ok=0; }
  # the demo video (attached by hand later, but confirm it exists)
  [ -f docs/app-store/appstore-demo.mov ] && print "  [ok] demo video present (attach by hand — Step 2b)" || print "  [warn] docs/app-store/appstore-demo.mov not found"
  # signing note
  [ -f fastlane/Matchfile ] && print "  [ok] Matchfile present (signing set up)" \
    || print "  [ACTION] no Matchfile — App Store signing certs must be set up ONCE with an Admin key (Step 0c). The build/upload will fail until then."
  print ""
  [ "$ok" -eq 1 ] && print "preconditions OK" || { print "FIX the [MISSING] items above first."; return 1; }
}

create_record() {
  print "=== create the ASC app record (fastlane produce) ==="
  print "    A brand-new app has no record; deliver needs it to exist first."
  set -a; source fastlane/.env; set +a
  fastlane produce create \
    --username "$APPLE_ID" \
    --app_identifier "$BUNDLE" \
    --app_name "$APP_NAME" \
    --sku "$SKU" \
    --team_id "$TEAM" \
    --platforms "osx" \
    --language "en-US" \
    || { print "  produce failed — the record may already exist (fine) or the bundle id needs registering (Step 0b)."; }
}

submit() {
  print "=== build + upload + SUBMIT FOR REVIEW (fastlane mac submit) ==="
  print "    Builds the App-Store .pkg (upload-only; Gatekeeper rejects it locally —"
  print "    never install it), uploads, pushes metadata/age-rating/pricing, submits."
  cd fastlane && bundle exec fastlane mac submit
}

manual_gates() {
  cat <<'EOF'

=== MANUAL GATES — no API, do these in the browser ===
  * App Privacy: ASC -> Marlin -> App Store -> Trust & Safety -> App Privacy ->
    "Data Not Collected" -> PUBLISH.  (Submission fails without it.)
  * Demo video: attach docs/app-store/appstore-demo.mov to App Review Information
    (or a Resolution Center reply if a 2.1 request comes back).
  * Notes: paste the items 2-7 block from docs/app-store/REVIEW-NOTES.md into the
    App Review Information Notes field.
(After approval — and only then — tag: git tag v1.0.0 && git push origin v1.0.0)
EOF
}

case "${1:-guided}" in
  check)   check ;;
  create)  check && create_record ;;
  submit)  check && submit ;;
  guided)
    check || exit 1
    pause "About to CREATE the ASC app record"
    create_record
    manual_gates
    pause "Do the App Privacy publish + Notes now (browser), THEN continue to submit"
    submit
    print "\nSubmitted. Attach the demo video if App Review asks (Resolution Center)."
    ;;
  *) print "usage: $0 [check|create|submit]"; exit 2 ;;
esac
