#!/bin/zsh
# Overnight adversarial campaign orchestrator for Marlin. Builds nothing (the app is
# built separately); it STAGES fixtures, runs the suite, isolates hang-risk plans
# through hang-guard.sh (canary-verified freeze detection), sweeps for filesystem
# escapes from the filename fuzz, and leaves a per-run report + screenshots for review.
#
# Usage: run-adversarial.sh            # full campaign
#        run-adversarial.sh <plan>     # a single plan through the right path
set -u
HERE="${0:A:h}"
ROOT="${HERE:h}"
AP=/Users/jschwefel/.local/bin/autopilot
APP="/tmp/marlin-derived/Build/Products/Debug/Marlin.app"
OUT="/tmp/marlin-adversarial/$(date +%s 2>/dev/null || echo run)"
mkdir -p "$OUT"
cd "$ROOT"

# Plans that can FREEZE the app — routed through the canary hang-guard, run last.
HANG_RISK=(adversarial-find-replace-regex adversarial-blns-buffer adversarial-markdown-fuzz)

echo "=== pre-flight ==="
[ -d "$APP" ] || { echo "FATAL: $APP not built. Build it first."; exit 1; }
$AP doctor 2>&1 | grep -iE 'accessibility|screen recording'
uitests/stage-fixtures.sh >/dev/null && echo "  fixtures staged"
pkill -x Marlin 2>/dev/null; sleep 1

# Snapshot the filesystem OUTSIDE the fuzz folder, to detect escapes afterward.
ESCAPE_BASELINE="$OUT/escape-baseline.txt"
find /tmp -maxdepth 2 -newer /tmp/marlin-fuzz-folder 2>/dev/null | sort > "$ESCAPE_BASELINE" || true

run_normal() {
  local plan="$1" name="$(basename "$plan" .json)"
  echo "── $name ──"
  $AP run "$plan" --artifacts "$OUT/$name" --keep-going --record "$OUT/$name.mov" --record-display \
     > "$OUT/$name.log" 2>&1
  local rc=$?
  grep -E 'RESULT|\[fail\]|\[error\]|did not' "$OUT/$name.log" | tail -3
  pkill -x Marlin 2>/dev/null; sleep 1
  echo "$name: rc=$rc" >> "$OUT/summary.txt"
}

is_hang_risk() { local n="$1"; for h in "${HANG_RISK[@]}"; do [ "$n" = "$h" ] && return 0; done; return 1; }

if [ "$#" -ge 1 ]; then
  PLANS=("uitests/$(basename "$1" .json).json")
else
  # normal plans first, hang-risk last
  PLANS=(uitests/adversarial-filename-fuzz.json uitests/adversarial-settings-fuzz.json uitests/adversarial-tab-storm.json)
  for h in "${HANG_RISK[@]}"; do PLANS+=("uitests/$h.json"); done
fi

for plan in "${PLANS[@]}"; do
  name="$(basename "$plan" .json)"
  if is_hang_risk "$name"; then
    echo "── $name (hang-guarded) ──"
    uitests/hang-guard.sh "$plan" 15 45 | tee -a "$OUT/summary.txt"
  else
    run_normal "$plan"
  fi
done

echo "=== filesystem-escape sweep (filename fuzz containment) ==="
# Anything new outside the fuzz folder that traversal may have created.
find /tmp -maxdepth 3 -newer /tmp/marlin-fuzz-folder 2>/dev/null \
  | grep -vE '/marlin-fuzz-folder|/marlin-adversarial|/marlin-hangguard|/marlin-ap-' \
  | sort > "$OUT/escape-after.txt" || true
if [ -s "$OUT/escape-after.txt" ]; then
  echo "  ⚠️ POSSIBLE ESCAPES (review — traversal may have written outside the fuzz dir):"
  cat "$OUT/escape-after.txt"
else
  echo "  no filesystem escapes detected (names contained)"
fi

echo ""
echo "=== summary ==="; cat "$OUT/summary.txt" 2>/dev/null
echo "screenshots + .mov + report.json per plan under: $OUT"
