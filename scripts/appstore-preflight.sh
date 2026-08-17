#!/bin/zsh
# Pre-flight checks for a Mac App Store build — everything verifiable WITHOUT a
# developer account. Catches common rejection causes before you ever upload.
# Builds a Release .app and inspects it. Exit 0 = all green.
set -e
cd "$(dirname "$0")/.."
fail=0
ok()   { print "  ✅ $1" }
bad()  { print "  ❌ $1"; fail=1 }

# Build into a clean, controlled path and inspect THAT EXACT app. The old version
# hunted for the app at a hardcoded scratch path with a broad `find` fallback, which
# silently inspected a STALE Release build (wrong version, no sandbox) — a lying
# instrument. A dedicated derivedDataPath removes the guessing.
DERIVED="$(mktemp -d)/preflight"
trap 'rm -rf "${DERIVED%/preflight}"' EXIT
print "==> Building Release app to inspect (clean path)…"
xcodebuild -project App/marlin.xcodeproj -scheme marlin -configuration Release \
  -derivedDataPath "$DERIVED" ARCHS=arm64 ONLY_ACTIVE_ARCH=YES build >/dev/null 2>&1 \
  || { print "build failed"; exit 1 }
APP="$DERIVED/Build/Products/Release/marlin.app"
[[ -d "$APP" ]] || { print "  ❌ build did not produce $APP"; exit 1 }
PLIST="$APP/Contents/Info.plist"
print "    inspecting: $APP\n"

print "Info.plist keys:"
for k in CFBundleIdentifier CFBundleShortVersionString CFBundleVersion \
         LSApplicationCategoryType LSMinimumSystemVersion NSHumanReadableCopyright \
         ITSAppUsesNonExemptEncryption NSPrincipalClass; do
  v=$(/usr/libexec/PlistBuddy -c "Print $k" "$PLIST" 2>/dev/null) && ok "$k = $v" || bad "$k MISSING"
done

print "\nSandbox / signing:"
ENT=$(codesign -d --entitlements - "$APP" 2>/dev/null)
print "$ENT" | grep -q "app-sandbox" && ok "App Sandbox entitlement present" || bad "NOT sandboxed (App Store requires it)"
print "$ENT" | grep -qi "temporary-exception" && bad "uses a temporary-exception entitlement (review scrutiny)" || ok "no temporary-exception entitlements"
codesign -dv "$APP" 2>&1 | grep -q "flags=.*runtime" && ok "Hardened Runtime on" || print "  ⚠️  Hardened Runtime flag not seen (set at distribution signing)"
# get-task-allow is the debug entitlement; the notary AND App Store review reject it
# (Publishing Doctrine §4.2a). A plain `build` (dev signing) HAS it; the App Store
# ARCHIVE strips it. This preflight inspects a dev build, so this is expected here and
# only a WARNING — but it MUST be re-checked as ❌ on the actual archived .app/.pkg.
if print "$ENT" | grep -qi "get-task-allow"; then
  print "  ⚠️  get-task-allow present (expected in a dev build; the App Store ARCHIVE must strip it — verify on the archive, not here)"
else
  ok "no get-task-allow (debug entitlement)"
fi

print "\nForbidden / sandbox-incompatible APIs in source:"
if grep -rEn "NSTask|Process\(\)|\bsystem\(|popen\(|\bfork\(\)" Sources/MarlinKit/*.swift | grep -v "//" >/dev/null; then
  bad "found a process-spawning API (not allowed in sandbox)"
else ok "no process-spawning APIs"; fi
if grep -rEn "performSelector|NSClassFromString|_private" Sources/MarlinKit/*.swift | grep -v "//" >/dev/null; then
  bad "possible private-API usage — review"
else ok "no obvious private-API usage"; fi

print "\nArchitectures:"
ARCHS=$(lipo -archs "$APP/Contents/MacOS/marlin" 2>/dev/null)
[[ "$ARCHS" == *arm64* ]] && ok "arm64 present ($ARCHS)" || bad "arm64 missing"

print ""
if (( fail )); then print "PREFLIGHT: ❌ issues above"; exit 1; else print "PREFLIGHT: ✅ all green"; fi
