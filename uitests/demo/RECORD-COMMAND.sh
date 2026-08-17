#!/bin/zsh
# Produce the App Store demo video. Records to the transient build/ dir, then
# (after you VERIFY it — see below) promote it to the durable, tracked home
# docs/app-store/appstore-demo.mov, which is the file you attach in ASC.
#
# Preconditions (all checked by this script):
#   - AutoPilot >= 3.6.3 (launch capture), marlin NOT running (launch must be on camera),
#     fixtures staged to /tmp, a clean desktop, Screen Recording permission granted.
set -e
cd "$(dirname "$0")/../.."

RAW="build/appstore-demo.mov"                 # transient render target
FINAL="docs/app-store/appstore-demo.mov"      # durable, tracked, the one you attach

APVER=$(/Users/jschwefel/.local/bin/autopilot --version | awk '{print $2}')
echo "AutoPilot: $APVER (need >= 3.6.3 for launch capture)"

# Stage fixtures the sandboxed app reads from /tmp.
uitests/stage-fixtures.sh >/dev/null
# The demo does NOT use wrapline.txt (that's home-on-wrapped-line's fixture); remove
# it so no stale Recent/LaunchServices reference can pop a Finder "can't be found"
# alert into frame 0.
rm -f /tmp/marlin-ap-wrapline.txt

# Clean the SCREEN state: dismiss any stray dialog left over from prior runs and
# close Finder windows — a leftover alert would be captured at frame 0 by
# --record-display. (This is why a clean-desktop take needs an explicit sweep.)
osascript -e 'tell application "System Events" to key code 53' 2>/dev/null || true
osascript -e 'tell application "Finder" to close every window' 2>/dev/null || true

# ORDER MATTERS: kill Marlin FIRST, before clearing session state. Marlin RE-SAVES
# `sessionWindows` when it quits, so clearing the key while it is still running gets
# overwritten by the quit-time save — the stale wrapline tab comes back and pops a
# Finder "can't be found" alert into frame 0. Kill → wait for the quit-save → then
# clear, so our clear is the LAST write.
pkill -x Marlin 2>/dev/null || true
sleep 2
pgrep -x Marlin >/dev/null && { echo "ERROR: Marlin still running — launch won't be captured"; exit 1; }

# Session hygiene (now that Marlin is fully quit): clear the session-restore keys so
# no stale tab/folder is reopened. `sessionWindows` = the tabs Marlin reopens;
# `sidebarRootBookmarks` = the folder roots. Keep the sidebar visible (showSidebar ON)
# so the sidebar segment renders. Do NOT pass --reset-state to the demo — it resets
# showSidebar OFF mid-flow and breaks the sidebar segment.
defaults delete io.github.jschwefel-workshop.marlin sessionWindows 2>/dev/null || true
defaults delete io.github.jschwefel-workshop.marlin sidebarRootBookmarks 2>/dev/null || true
defaults write io.github.jschwefel-workshop.marlin showSidebar -bool true
# Clear the macOS Recent Documents shared file list for Marlin — the REAL source of a
# stale "marlin-ap-wrapline.txt can't be found" Finder alert (it lives in
# ~/Library/Application Support/com.apple.sharedfilelist, NOT in Marlin's defaults).
rm -f "$HOME/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/io.github.jschwefel-workshop.marlin.sfl4" 2>/dev/null || true
killall cfprefsd 2>/dev/null || true

mkdir -p build
rm -f "$RAW"

/Users/jschwefel/.local/bin/autopilot run uitests/demo/marlin-demo.json \
  --record "$RAW" --record-display \
  --demo --demo-menu-open --demo-menu-dwell 800

echo "Recorded: $RAW"
echo
echo "NEXT — verify the artifact, THEN promote (Publishing Doctrine §4a.1):"
echo "  1. ffmpeg -ss 0 -i $RAW -frames:v 1 /tmp/f0.png   # frame 0 MUST show desktop, marlin NOT open"
echo "  2. spot-check later frames: features legible, menu captions visible"
echo "  3. promote to the durable home:  cp $RAW $FINAL"
echo "     (commit $FINAL on a branch — NOT main; main is owner-gated + the remote"
echo "      refuses a main push. It is the file attached in ASC Resolution Center.)"
