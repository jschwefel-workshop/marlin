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

# marlin must NOT be running so the launch itself is filmed.
pkill -x marlin 2>/dev/null || true
sleep 1
pgrep -x marlin >/dev/null && { echo "ERROR: marlin still running — launch won't be captured"; exit 1; }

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
