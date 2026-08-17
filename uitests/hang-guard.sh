#!/bin/zsh
# Run a hang-RISK AutoPilot plan under a wedge detector with CANARIES, so a real
# freeze becomes a recorded, reproduced DEFECT instead of a stalled overnight run —
# and so a merely-SLOW operation is never mislabeled a freeze.
#
# Discipline (owner's instruction): don't jump the gun; be able to kill → restart →
# confirm; then fix.
#
# CANARIES — the detector must prove ITSELF, not just watch a clock:
#   Canary A (liveness heartbeat): every 2s, ask the AX API for the app's window.
#     A responsive main thread answers in milliseconds even while a background op
#     grinds. If the canary keeps answering, the app is WORKING (slow ≠ frozen) and
#     we do NOT kill — that is the "don't jump the gun" guarantee, made concrete.
#   Canary B (stuck-stack proof): take TWO `sample`s a few seconds apart. A wedged
#     main thread shows the SAME top frame both times (no progress). A slow-but-
#     working thread moves. Identical hot frame across samples = definitively wedged.
#   Canary C (self-test): before the run, confirm the canary itself works against a
#     KNOWN-GOOD launch — if the canary can't see a healthy app, the detector is
#     broken and we abort rather than emit false freezes.
#
# A freeze is declared ONLY when: hard wall-clock exceeded AND canary A stopped
# answering AND canary B shows a stuck stack. Then: kill -9 → restart → reproduce.
#
# Usage: hang-guard.sh <plan.json> [soft_sec] [hard_sec]
set -u
PLAN="${1:?plan required}"
SOFT="${2:-15}"
HARD="${3:-45}"
AP=/Users/jschwefel/.local/bin/autopilot
APP="Marlin"
APP_PATH="/tmp/marlin-derived/Build/Products/Debug/${APP}.app"
LOG="/tmp/marlin-hangguard/$(basename "$PLAN" .json)"
mkdir -p "$LOG"

# Canary A: liveness — does the app answer AX right now? 0 = alive, 1 = unresponsive.
canary_live() { $AP find "$APP_PATH" --role AXWindow >/dev/null 2>&1; }

# Canary B: is the main thread stuck? compare the hot frame of two samples.
# echoes "STUCK" or "MOVING" (or "GONE" if the process vanished).
canary_stuck() {
  local mpid=$(pgrep -x "$APP" | head -1)
  [ -z "$mpid" ] && { echo GONE; return; }
  sample "$mpid" 1 -mayDie -file "$LOG/s1.txt" >/dev/null 2>&1
  sleep 3
  sample "$mpid" 1 -mayDie -file "$LOG/s2.txt" >/dev/null 2>&1
  # top user frame of the main thread from each sample
  local f1=$(grep -m1 -E '^\s+[0-9]+ ' "$LOG/s1.txt" 2>/dev/null | sed 's/[0-9]//g')
  local f2=$(grep -m1 -E '^\s+[0-9]+ ' "$LOG/s2.txt" 2>/dev/null | sed 's/[0-9]//g')
  if [ -n "$f1" ] && [ "$f1" = "$f2" ]; then echo STUCK; else echo MOVING; fi
}

# Canary C: self-test the detector against a known-good launch before trusting it.
selftest() {
  pkill -x "$APP" 2>/dev/null; sleep 1
  open -n "$APP_PATH" --args --reset-state; sleep 4
  if canary_live; then echo "  canary self-test PASS (detector sees a healthy app)"; pkill -x "$APP" 2>/dev/null; sleep 1; return 0
  else echo "  *** canary self-test FAILED — detector is broken, aborting (no false freezes) ***"; pkill -x "$APP" 2>/dev/null; return 9; fi
}

run_once() {
  local tag="$1"
  $AP run "$PLAN" --artifacts "$LOG/$tag-artifacts" --keep-going > "$LOG/$tag.out" 2>&1 &
  local runpid=$! t=0 livefail=0
  while kill -0 "$runpid" 2>/dev/null; do
    sleep 2; t=$((t+2))
    if [ "$t" -ge "$SOFT" ]; then
      if canary_live; then livefail=0; echo "t=${t}s canaryA=alive" >> "$LOG/$tag.probe"
      else livefail=$((livefail+1)); echo "t=${t}s canaryA=UNRESPONSIVE(#$livefail)" >> "$LOG/$tag.probe"; fi
    fi
    if [ "$t" -ge "$HARD" ]; then
      # Only now, and only if liveness already failed, confirm with the stuck-stack canary.
      if [ "$livefail" -ge 2 ]; then
        local st=$(canary_stuck)
        echo "t=${t}s HARD reached; canaryB=$st" >> "$LOG/$tag.probe"
        if [ "$st" = "STUCK" ] || [ "$st" = "GONE" ]; then
          echo "WEDGED (canaryA unresponsive x$livefail + canaryB=$st) — force-killing" | tee "$LOG/$tag.wedged"
          kill -9 "$runpid" 2>/dev/null; pkill -9 -x "$APP" 2>/dev/null; return 2
        fi
      fi
      # canary A still answering (or stack still MOVING) at hard limit = SLOW, not frozen.
      echo "t=${t}s hard limit but app still responsive/moving — SLOW, not a freeze; letting it finish" >> "$LOG/$tag.probe"
      HARD=$((HARD+30))   # extend once; a genuinely slow op gets more rope
    fi
  done
  wait "$runpid"; local rc=$?; pkill -x "$APP" 2>/dev/null; return $rc
}

echo "=== hang-guard: $PLAN (soft=${SOFT}s hard=${HARD}s) ==="
selftest || exit 9
run_once first; RC1=$?
if [ "$RC1" -eq 2 ]; then
  echo "  first run WEDGED — restarting to confirm reproducibility"
  sleep 2; pkill -9 -x "$APP" 2>/dev/null; sleep 1
  run_once confirm; RC2=$?
  if [ "$RC2" -eq 2 ]; then echo "  *** CONFIRMED FREEZE (2/2) — real defect. stacks: $LOG/s*.txt ***"; exit 2
  else echo "  wedged once, not on confirm (rc=$RC2) — INCONCLUSIVE, not jumping the gun. See $LOG."; exit 3; fi
else
  echo "  no wedge (rc=$RC1)."; exit 0
fi
