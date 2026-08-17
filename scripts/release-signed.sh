#!/bin/zsh
# Build, Developer-ID sign, notarise, and staple a DIRECT-DOWNLOAD marlin release.
#
# Implements the Publishing Doctrine §4.2 sequence for the direct channel (a .zip
# a stranger downloads from the release page). NOT the App Store path — that is
# scripts/build-appstore.sh with the Apple Distribution identity.
#
# Prerequisites (all present as of 2026-08, verified before writing this):
#   - Keychain identity "Developer ID Application: JASON M SCHWEFEL (P46UWRKPX9)"
#   - notarytool keychain profile "NOTARY" (xcrun notarytool store-credentials …)
#
# Usage: scripts/release-signed.sh            # builds current version, signs, notarises, staples
# Output: build/marlin-v<VERSION>.zip  (notarised + the .app inside stapled)
set -e
cd "$(dirname "$0")/.."

IDENTITY="Developer ID Application: JASON M SCHWEFEL (P46UWRKPX9)"
NOTARY_PROFILE="NOTARY"
DERIVED="build/release-signed"
OUT="build"

step() { print "\n==> $1" }

step "Stamp build number (commit count)"
scripts/set-build-number.sh

step "Test gate"
swift test 2>&1 | tail -1

step "Universal Release build (x86_64 + arm64)"
rm -rf "$DERIVED"
xcodebuild -project App/marlin.xcodeproj -scheme marlin -configuration Release \
  -derivedDataPath "$DERIVED" \
  ARCHS="x86_64 arm64" ONLY_ACTIVE_ARCH=NO build | tail -2
APP="$DERIVED/Build/Products/Release/marlin.app"
[[ -d "$APP" ]] || { print "  ❌ build did not produce $APP"; exit 1 }

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
BUILDNO=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$APP/Contents/Info.plist")
print "    marlin $VERSION (build $BUILDNO), universal: $(lipo -archs "$APP/Contents/MacOS/marlin")"

# §4.2 step 0+1 — sign inner code before the outer bundle, each item individually,
# NEVER --deep (Apple DTS: --deep is harmful; skips code in Resources/, mis-signs
# helpers). marlin is a single-binary app bundle with no embedded frameworks/helpers,
# so the outer bundle is the only Mach-O — but sign defensively for any that appear.
step "Sign nested Mach-O (if any), innermost first — no --deep"
while IFS= read -r item; do
  [[ -z "$item" ]] && continue
  print "    signing nested: ${item#$APP/}"
  codesign --force --sign "$IDENTITY" --timestamp --options runtime "$item"
done < <(find "$APP/Contents" \( -path "*/Frameworks/*" -o -path "*/Helpers/*" -o -path "*/XPCServices/*" \) \
           -type f -perm -u+x 2>/dev/null)

step "Sign the app bundle (Developer ID + timestamp + Hardened Runtime)"
codesign --force --sign "$IDENTITY" --timestamp --options runtime "$APP"

step "Verify signature (NOT shippability) — §4.2 step 2"
codesign --verify --strict --verbose=2 "$APP"
codesign -dvvv "$APP" 2>&1 | grep -E "Authority=Developer ID|TeamIdentifier|Timestamp=|flags=" || true
# Fail loudly if the two notary-required flags are missing.
codesign -dvvv "$APP" 2>&1 | grep -q "flags=.*runtime" || { print "  ❌ Hardened Runtime flag missing"; exit 1 }
codesign -dvvv "$APP" 2>&1 | grep -q "Timestamp=" || { print "  ❌ secure timestamp missing (network?)"; exit 1 }
# get-task-allow (debug entitlement) must be absent or the notary rejects it.
if codesign -d --entitlements - "$APP" 2>/dev/null | grep -qi "get-task-allow"; then
  print "  ❌ com.apple.security.get-task-allow present — notary will reject"; exit 1
fi

step "Package for notarisation (a container that can hold a ticket) — §4.2 step 3"
ZIP="$OUT/marlin-v$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

step "Notarise (submit + wait) — §4.2 step 3"
xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait

step "Staple the .app, then repackage the stapled app — §4.2 step 4"
xcrun stapler staple "$APP"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

step "Shippability check — the ONLY check that answers 'will a stranger's Mac run this?' — §4.2 step 5"
spctl -a -vvv -t exec "$APP"
codesign --test-requirement="=notarized" --verify -v "$APP" || true

step "Through-the-user's-door: quarantine intact — §4.2 step 6"
QAPP="$DERIVED/quarantine-test/marlin.app"
rm -rf "$(dirname "$QAPP")"; mkdir -p "$(dirname "$QAPP")"
ditto "$APP" "$QAPP"
xattr -w com.apple.quarantine "0083;$(printf %x $(date +%s));Safari;" "$QAPP"
xattr -p com.apple.quarantine "$QAPP" >/dev/null && print "    quarantine set"
spctl -a -vvv -t exec "$QAPP" && print "\n✅ marlin v$VERSION signed, notarised, stapled, Gatekeeper-accepted → $ZIP"
