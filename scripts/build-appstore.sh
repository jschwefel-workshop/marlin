#!/bin/zsh
# Build a Mac App Store archive of marlin and export an uploadable .pkg.
# Team ID is set in scripts/ExportOptions-AppStore.plist (P46UWRKPX9).
#
# Usage: scripts/build-appstore.sh
#   MEDIT_SKIP_TESTS=1  skip the swift-test gate (it opens GUI windows / steals focus)
set -e
cd "$(dirname "$0")/.."
ARCHIVE="build/marlin.xcarchive"
EXPORT_DIR="build/appstore-export"
OPTS="scripts/ExportOptions-AppStore.plist"

echo "==> Stamp build number from commit count"
scripts/set-build-number.sh

if [[ "$MEDIT_SKIP_TESTS" == "1" ]]; then
  echo "==> Test gate SKIPPED (MEDIT_SKIP_TESTS=1)"
else
  echo "==> Test gate (swift test opens GUI windows and steals focus — set MEDIT_SKIP_TESTS=1 to skip)"
  swift test 2>&1 | tail -1
fi

echo "==> Archive (universal, Release)"
rm -rf "$ARCHIVE"
xcodebuild -project App/marlin.xcodeproj -scheme marlin -configuration Release \
  -archivePath "$ARCHIVE" \
  ARCHS="x86_64 arm64" ONLY_ACTIVE_ARCH=NO \
  archive | tail -2

if grep -q REPLACE_WITH_TEAM_ID "$OPTS"; then
  echo ""
  echo "==> STOP: export needs the Apple Developer Team ID."
  echo "    Archive is ready at: $ARCHIVE"
  echo "    Fill teamID in $OPTS (replace REPLACE_WITH_TEAM_ID), then re-run,"
  echo "    or use Xcode Organizer → Distribute App → App Store Connect."
  exit 0
fi

echo "==> Export for App Store"
rm -rf "$EXPORT_DIR"
# -allowProvisioningUpdates lets xcodebuild talk to Apple and CREATE any missing
# signing assets automatically — the App Store provisioning profile AND the
# "Mac Installer Distribution" certificate the .pkg needs (we otherwise only have
# Developer ID Installer, which is for direct download, not the store). This is why
# the export previously failed with "No signing certificate 'Mac Installer
# Distribution' found" — the flag was absent, so xcodebuild couldn't self-provision.
#
# Creating certs requires an authenticated session; use the App Store Connect API
# key (same env the fastlane lanes read; loaded from fastlane/.env if present).
[[ -f fastlane/.env ]] && { set -a; source fastlane/.env; set +a; }
: "${ASC_KEY_ID:?set ASC_KEY_ID (or provide fastlane/.env)}"
: "${ASC_ISSUER_ID:?set ASC_ISSUER_ID}"
: "${ASC_KEY_PATH:?set ASC_KEY_PATH}"
xcodebuild -exportArchive -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$OPTS" -exportPath "$EXPORT_DIR" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$ASC_KEY_PATH" \
  -authenticationKeyID "$ASC_KEY_ID" \
  -authenticationKeyIssuerID "$ASC_ISSUER_ID" | tail -4
echo "==> Done. Upload the .pkg in $EXPORT_DIR via Transporter or:"
echo "    xcrun altool --upload-app -f \"$EXPORT_DIR\"/*.pkg -t macos --apiKey … --apiIssuer …"
