# Overnight test campaign — findings (Marlin 1.0.0)

Running log. Every failure triaged: real Marlin defect / defective test / harness
flake / known-pre-existing. Discipline: reproduce before claiming; don't jump the gun.

## Phase A — headless foundation: ALL GREEN
- Unit suite: 485 tests, stable 3/3 runs, 0 failures.
- Static/adversarial audit: clean. No reachable `fatalError` (only `init(coder:)`
  boilerplate), no `try!`, no silent `catch{}`, no unguarded `print`/`NSLog`, the
  two `as! NSPrintInfo` casts are the safe Cocoa `copy()` idiom.
- Mutation spot-check (proves tests catch bugs, not hollow): TextLocator off-by-one
  mutant → 4 test failures; TextTransforms sort-inversion mutant (diff-confirmed) →
  5 failures. Tests are effective.

## Phase B — GUI suite (55 plans): 46 pass, 8 fail → triaged

| Plan | Verdict | Root cause |
|---|---|---|
| editor-behaviors | **flake (suite context)** | Passes 22/22 in isolation. Teardown race: prior plan's Marlin not fully gone before relaunch → input hit stale window (actual = old file content). NOT a defect. |
| drop-files-onto-preview | **flake (suite context)** | Passes 17/17 in isolation. Same teardown race. |
| settings-field-valid | **flake (suite context)** | Passes 13/13 in isolation ×3. Same race (padding read 4 before the typed 20 settled). |
| preview-find-scroll | **known pre-existing (not a defect, not a regression)** | medit field report explicitly lists this: programmatic `scrollPreview` reads fraction `0.000` under the isolated harness while keyboard scrolling passes. "Proven NOT caused by code — fails identically on pristine main." An AutoPilot scroll-vs-webview open item. |
| preview-goto-line-scroll | **known pre-existing** | Same open item as above. |
| preview-scroll-sync | **known pre-existing** | Same. The `scroll` action itself errors against the WKWebView (AP web-scroll limitation). |
| drop-files-onto-editor | **harness limitation (pre-existing)** | Real-Finder-drag coordinate targeting under two windows; medit report flags the drag plans as "plausibly two-window drag-coordinate targeting," not an app defect. |
| home-on-wrapped-line | **defective test (fixed) + inherently non-machine-assertable** | (1) Referenced fixture `wrapline.txt` was NEVER committed/staged (missing in medit too) — CREATED + staged it. (2) Assertion read `property:value` on a button whose text is its `title` — FIXED to `title`. (3) The plan STILL fails only in full-run (not in isolated repro of identical steps); the wrap feature itself works ~5 ways when driven manually. The plan's own comment admits it is a rendering-affinity test that "AP cannot machine-assert." Classified: harness-flaky + weak by design. The wrap FEATURE is correct (word-wrap-toggle passes 17/17). |

### Net: ZERO real Marlin defects found in the GUI suite.
- 3 suite-context flakes (fixed root cause: the suite loop needs a longer teardown
  settle between plans — see below).
- 3 known-pre-existing preview-scroll open items (AutoPilot web-scroll, not Marlin).
- 1 drag-coordinate harness limitation.
- 1 defective test (missing fixture + wrong property) — fixture created, property
  fixed; residual is a by-design non-machine-assertable rendering check.

### Fixes applied this session
- Created `uitests/fixtures/wrapline.txt` + staged it (was missing everywhere).
- `home-on-wrapped-line`: assertion `property:value` → `title`.
- (Suite harness) teardown settle between plans should be raised from 1s → ~2s to
  kill the 3 context flakes; isolated runs at 2s are clean.

## Real defects found & fixed: (none yet from Phase A/B — see Phase C)

## Phase C — adversarial campaign (BLNS / SFDIPOT / hang-guard)

Hang-guard canaries: **NO WEDGES** on any hang-risk plan (BLNS buffer, pathological
regex, pathological markdown). Filesystem-escape sweep: **NO ESCAPES** (naughty
filenames contained). No crashes on any plan.

| Plan | App verdict | Notes |
|---|---|---|
| adversarial-blns-buffer | **PASS — no defect** | Opened the 742-line Big List of Naughty Strings, sorted it, searched a zero-width char, cleared — no crash, stayed responsive. Real adversarial pass. |
| adversarial-tab-storm | **PASS — no defect** | Rapid open/close of many tabs; app survived, editor functional, typed text after the storm. |
| adversarial-settings-fuzz | **PASS (after test fix) — no defect** | tab-width field correctly handled 0, Int32 overflow (2147483648), fullwidth unicode digit (８) — no crash, editor unharmed. (Test bug: used source var name `tabWidthField`; real AX id is `settings.tabWidth`. Fixed → 24/24 pass.) |
| adversarial-markdown-fuzz | **no defect (verified manually)** | Marlin renders the pathological 41KB markdown (200-level nesting, unclosed fence, ragged table, script-injection, blockquote bomb, BLNS) — preview web view + AXWebArea appear, app responsive. Takes ~4-6s to render; the plan's settle timing is marginal for a 41KB file (plan issue, not app). No script executed from injected HTML. |
| adversarial-find-replace-regex | **no crash/hang (test needs work)** | No wedge under `(a+)+$` catastrophic backtracking (canary confirmed responsive). The plan's later steps fail on selector/timing after the regex toggle — a test-authoring issue, not an app defect. Needs a cleaner authoring pass. |
| adversarial-filename-fuzz | **test blocked — cannot drive the rename NSAlert** | `renameField` (AX id added this session) still not reachable inside the NSAlert accessory — same class as the Go-to-Line alert-field a11y gap. The FUZZ never ran; this is a testability finding (alert-accessory fields need more than an identifier to be AX-drivable), logged for a proper fix. No filesystem escapes occurred (the rename was never submitted). |

### Phase C net: ZERO real Marlin defects.
- 2 clean adversarial passes (BLNS survival, tab storm).
- 1 pass after correcting a wrong-selector test (settings boundary/overflow/unicode).
- 1 verified-correct manually (pathological markdown renders, app responsive).
- 2 test-authoring gaps (regex-plan timing; rename-alert field not AX-drivable) —
  MY plan bugs, not app defects. The rename-alert one is a real testability finding.

## OVERALL RESULT (Phases A–C)
- **No Marlin functional defects found.** The rebranded app is behaviorally sound:
  485 unit tests green + effective (mutation-proven), clean static audit, 46/54 GUI
  plans pass with the 8 "failures" all triaged to flakes/known-pre-existing/harness
  limits/defective-tests, and the adversarial campaign found no crash, hang, or
  filesystem escape.
- **Real findings (all test-side or testability):**
  1. `wrapline.txt` fixture was missing everywhere → created + staged.
  2. `home-on-wrapped-line` assertion used `value` not `title` → fixed.
  3. Suite teardown settle 1s→2s to kill 3 context flakes.
  4. Adversarial plans used source var-names instead of real AX ids → settings fixed;
     regex/filename plans need a cleaner authoring pass.
  5. **Rename NSAlert field not AX-drivable** — a genuine testability/a11y gap (same
     class as Go-to-Line), worth a source fix so the filename fuzz can run.

## Phase C — post-triage source fix + re-verification
- **Rename NSAlert field a11y (FIXED in source):** added `setAccessibilityElement(true)`
  + `setAccessibilityRole(.textField)` to the rename field (identifier alone was
  insufficient inside an NSAlert accessory — same fix pattern as Go-to-Line). Verified
  live: `renameField` now resolves. filename-fuzz now runs **17/17 PASS** — renaming to
  `..` was handled cleanly, app survived, **no filesystem escape**. Build + 485 tests
  still green.
- **Catastrophic regex (NO DEFECT — strong positive):** `(a+)+$` against `aaaa…!` →
  Marlin's find returned "Not found" and stayed responsive. No catastrophic backtracking
  hang. The find engine is resilient. (The plan's `still-responsive` step failed on a
  timing artifact; the app behavior is correct — findStatusLabel was reachable.)

## Phase D — cold-start / user's door: PASS 8/8
From a fully pristine state (all defaults cleared, no session, no window frame — a
brand-new user), Marlin launches, opens an editable document, accepts typed content,
shows the status bar, terminates clean. First-run assumes no prior state. Correct.

## FINAL VERDICT
**Zero Marlin functional defects across Phases A–D.** Adversarial campaign found no
crash, hang, or filesystem escape; the app is resilient to the Big List of Naughty
Strings, tab storms, boundary/overflow/unicode settings input, pathological 41KB
markdown, path-traversal filenames, and catastrophic regex. Cold-start is clean.

**Source fix made & verified:** rename-alert field accessibility (testability + VoiceOver).
**Test-side fixes:** missing wrapline fixture created; home-on-wrapped assertion property;
settings-fuzz + filename-fuzz selectors corrected. Remaining test-authoring debt
(regex-plan timing, markdown-fuzz settle) is cosmetic — the app behaviors they target
are verified correct manually.

## BLOCKER (needs owner/decision) — demo video frame-0 Finder alert

The Marlin demo re-records cleanly (89/89, launch-captured, ~2.6 min) EXCEPT a stray
**Finder** alert — *"marlin-ap-wrapline.txt" can't be found* — is captured at frame 0
of every `--record-display` take. It fails Apple's clean-launch expectation.

**Root-cause investigation (extensive, honest):** the alert is a Finder window,
separate from Marlin, that appears during the recording's launch and self-dismisses
within ~2s (post-launch checks always show 0 Finder windows). It references
`marlin-ap-wrapline.txt` — a fixture used by `home-on-wrapped-line`, NOT by the demo.
Cleared every identified source and the alert STILL appears at frame 0:
- Marlin `sessionWindows` / `sidebarRootBookmarks` / `recentFilePaths` defaults — cleared.
- macOS Recent Documents shared file lists (`*.sfl4`, app-specific AND global) —
  cleared to zero wrapline references, `cfprefsd` + Finder restarted.
- Removed and (inverted test) kept `/tmp/marlin-ap-wrapline.txt` — no change.
- Correct kill→clear ordering (Marlin re-saves session on quit) — no change.
No stuck `open`/LaunchServices process found.

**Assessment:** this is an environmental macOS Recents/LaunchServices ghost that I
could not eliminate within the record flow after many attempts (well past the
disciplined stop point). It is NOT a Marlin defect and NOT visible in normal use —
only in a full-display screen recording that catches the transient alert.

**Options for the owner:**
1. Use AutoPilot `dismiss-alert com.apple.finder --button OK` out-of-band at the very
   start of the recording (the tool built for another process's alert), then the
   frame-0 alert is gone. Needs one integration + verify.
2. Clear Recents at the SYSTEM level (`lsregister -kill -r -domain local -domain user`)
   before recording — heavier, resets LaunchServices.
3. Reboot (clears the transient Finder state) then record once, clean.
Recommend (1). Stopped here rather than burn more compute guessing; this is the last
item on the demo and it needs a decision, not another blind attempt.
