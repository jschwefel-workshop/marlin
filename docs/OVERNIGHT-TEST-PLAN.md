# Overnight test campaign — Marlin 1.0.0

Enterprise-grade, exhaustive. Standing screen permission for this session; every GUI
run ends clean (terminate, zero stray Marlin processes). Full standing permission to
build/launch/drive Marlin autonomously overnight.

## Grounding (researched, not invented — extend the wheel, don't rebuild it)

- **AutoPilot is the automated *human* tester.** It exists to do what a lazy human
  would do by hand against the live app — the human-only, exploratory, stupid-human-
  trick testing that unit tests and XCUITest scripts don't naturally cover. It is not
  a replacement for the unit suite; it is the top layer that catches what only a person
  poking at the running UI would find.
- **A passing step is NOT a correct app.** AutoPilot's `screenshot` is built in for a
  reason: an AX action succeeding says nothing about whether the screen is *right*
  (proven by the Go-to-Line failure — steps green, screen wrong). So this campaign
  **captures a screenshot at every meaningful state and I LOOK at it** — verify the
  artifact visually (Verification §3), never trust the exit code.
- **Adversarial input corpus = Big List of Naughty Strings (BLNS)**, 24 categories:
  reserved words, numeric edge (NaN/Inf/-0/overflow), control chars, whitespace
  variants (zero-width, NBSP), BOM/soft-hyphen/bidi overrides, RTL/mixed-direction,
  Zalgo/combining diacritics, CJK/emoji/ZWJ/skin-tone, homoglyphs/fullwidth,
  script/SQL/command/template/XXE injection, path traversal + null byte, format
  strings (%n/%s), reserved DOS filenames (CON/NUL/COM1), quote mismatches, terminal
  escape codes, encoding mismatches. Applied to: the editor buffer, find/replace,
  filenames the sidebar creates, and markdown source.
- **Exploratory heuristics = Hendrickson/Lyndsay/Emery cheat sheet:** SFDIPOT
  (Structure, Function, Data, Interfaces, Platform, Operations, Time), CRUD
  (Create/Read/Update/Delete a document and verify integrity at each step), boundary
  analysis (0, 1, max, max+1, empty, negative), RCRCRC for regression.
- **Attack the whole surface** (Verification §2): every menu item, every setting, every
  option; missing/conflicting/unknown inputs; wrong order; absent prerequisites; the
  degraded path — asserting it degrades *honestly*. The bar: **no input yields a panic,
  a stack trace, or a dead-end; every rejection is a clear, actionable state.**
- **Flaky ≠ tested by a few greens** (§2a): any timing/concurrency path runs ≫3× (≥20),
  report the pass rate.
- **Every defect → TWO fixes** (Testing-Strategy §2): the source, AND a test that FAILS
  without the fix (§3 negative control). Never weaken a test to make it pass (§9.2).

## Phase A — Headless foundation (no screen)
1. Unit/logic suite `swift test` — 485 baseline. Run 3× to confirm non-flaky; report rate.
2. Build the runnable **Marlin.app** (done: `/tmp/marlin-derived/.../Marlin.app`,
   id `io.github.jschwefel-workshop.marlin`, display "Marlin"). Confirm it launches.
3. Static/adversarial code audit: force-unwraps on external input, silent `try?`/empty
   catches, `fatalError`/`!` on reachable paths, unguarded debug output (Logging §3),
   file-I/O without error handling, TODO/FIXME.
4. Public-surface enumeration (Testing-Strategy §6): enumerate menus, settings keys, AX
   ids; each is exercised by a test or the gap is logged.
5. Mutation spot-check (§7) on highest-value pure logic (TextLocator, TextTransforms,
   ColumnSelection, encoding/line-endings): flip an operator/assertion, confirm a test
   goes red. A surviving mutant = a defective test → fix the test.

## Phase B — GUI: existing 55-plan suite against Marlin.app (screen)
6. Point AutoPilot at the built Marlin.app; stage marlin-ap-* fixtures. `doctor` first.
7. Run the FULL suite at **tryToBreakIt** with `--keep-going` so one failure doesn't halt
   the sweep; `--record` + per-state screenshots. Triage EVERY failure: real Marlin
   defect vs. stale medit-ism from the rebrand vs. flake. LOOK at the screenshots.
8. Re-run anything flaky ≥20× (§2a); report the pass rate, fix the root cause not the
   timeout.

## Phase C — Adversarial "stupid human tricks" (screen) — author NEW plans for the gaps
Extend BLNS + SFDIPOT into the editor's surfaces:
- **Buffer/editing:** paste each BLNS category; type Zalgo/RTL/emoji/ZWJ; megabyte
  paste; undo/redo past both ends; rapid select-all+delete loops; column-select
  pathological rectangles; overwrite-mode paste; caret nav through combining chars.
- **Find/replace:** catastrophic-backtracking regex, empty-match `.*`, `$0`/capture
  loops, replace-all on a huge doc, regex against BLNS content, invalid regex (must
  reject cleanly not hang).
- **Files (Data/Interfaces):** zero-byte, multi-MB, binary/garbage, invalid UTF-8,
  UTF-16/32+BOM, permission-denied, no-extension, reserved-name attempts, spaces/
  unicode/emoji in names, a file that changes/vanishes on disk mid-edit, symlink.
- **Windows/tabs (Time/Operations):** open/close storms, thousands of rapid new tabs,
  quit with many dirty docs, close-unsaved, session restore after a hard `kill -9`.
- **Markdown:** malformed/huge/deeply-nested; fence chars inside content; ragged
  tables; toggle preview while typing; BLNS inside markdown.
- **Settings:** every field with junk (negative tab width, huge/empty font), toggle
  every setting rapidly, verify persistence AND graceful rejection of bad input.
- Verify each with a **screenshot**, not just a green step.

## Phase D — Cold-start / user's door (screen)
9. Reset ALL state (defaults, saved session, window frame) → launch as a brand-new
   user → the core CRUD flow (create, open, edit, save, reopen). Nothing assumes prior
   state; first-run is correct.

## Reporting (morning)
Ranked defects log: repro · root cause · the source fix · the test that now fails
without it · retest result · screenshot evidence. Plus: what was attacked, pass rates
on flaky paths, and anything left open with the reason. No claim is made without the
artifact checked against the requirement.
