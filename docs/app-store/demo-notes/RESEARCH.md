# App Store demo video — research notes (verified this session, not from memory)

Purpose: produce the Guideline 2.1 demo screen recording for marlin's App Store
resubmission. This file records what was VERIFIED empirically so a later session
does not re-derive or trust stale memory.

## Ground truth sources read
- `README.md` Features section — authoritative feature inventory.
- `docs/MANUAL.md` — full walkthrough (not re-read line-by-line; README suffices for scope).
- `docs/app-store/REVIEW-NOTES.md` — the items 2–7 Notes + resubmit checklist; item 1
  (the recording) is a Resolution Center attachment, NOT a Notes item.
- 55 existing plans under `uitests/*.json` — the proven selector/menu catalog (below).
- AutoPilot bundled docs `~/.local/share/doc/autopilot/{MANUAL,AUTHORING}.md` — for
  `include`, recording flags, action reference.
- `docs/autopilot-feedback.md` — marlin/AP gotchas (some STALE — see below).

## AutoPilot facts (binary = /Users/jschwefel/.local/bin/autopilot, v3.6.0, verified)
- `run <plan> --record <file.mov>` records the run to a .mov via ScreenCaptureKit.
  Default records ONLY the target app window (cropped). `--record-display` = whole display.
  `--demo` adds highlight/caption/pace overlays. `--record-fps` (30), `--record-scale` (2),
  `--record-codec` (h264|hevc). Requires macOS 15+ and Screen Recording permission.
- `include`: a list of sub-plan files. Their STEPS are PREPENDED before the host plan's
  steps (flattened, in list order). Host plan's `target`/`defaults` win. Paths resolve
  relative to the DECLARING file's directory (nested plan → needs `../`). Cycle-detected,
  depth-limited. Files under a `setups/` dir are include-only (not run as standalone).
- `lint <plan|dir>` statically checks a plan (warns: no terminate, no waitFor before input).
- Suite run: `run <dir>` runs every *.json sequentially, one .mov per plan if `--record`
  is a directory.

## STALE feedback corrected by empirical check
- `docs/autopilot-feedback.md` (from marlin 2.7.x / older AP) says `,` and punctuation keys
  are unmapped → `cmd+,` impossible. **FALSE in AP 3.6.0**: `lint` accepts `cmd+,`,
  `cmd+plus`, `ctrl+home` with no decode error. Punctuation key map was fixed.
  (Still verify at RUN time, but parse is clean.)

## marlin gotchas that DO still apply
- Installed app `/Applications/marlin.app` is SANDBOXED (files.user-selected). It cannot
  open files from the repo path even via LaunchServices; it CAN open `/tmp`. So demo
  fixtures must be staged to `/tmp/marlin-ap-*` (via `uitests/stage-fixtures.sh`).
- `type` re-clicks the target to focus. Do NOT pre-click a field then `type` the same
  field — the focus click can drop selection/first-responder. Use `focus:false` on the
  `type` after an explicit focus click, matching existing plans.
- `editorTextView` exists only on a CODE tab. A `.md` tab shows the preview instead
  (unless preview toggled off). Switch tabs via `Window > <filename>` menu.

## PROVEN selectors / menu paths (extracted from passing plans)
Editor:        id=editorTextView; keyPress cmd+a / delete / cmd+z; auto-close brackets; auto-indent
Find&Replace:  keyPress cmd+f (find bar); id=findField, id=findStatusLabel, id=replaceField;
               menu Find > Find and Replace…; keyPress escape closes; Replace All = AXButton title "All"
Text xforms:   menu Edit > Text > {Make Upper Case, Make Lower Case, Sort Lines Ascending,
               Sort Lines Descending, Capitalize}
Column mode:   keyPress cmd+opt+b; id=columnModeLabel (BLK pill)
Md toolbar:    id=mdStyle.bold, mdStyle.italic, mdStyle.code (click) — only on .md tab
Md preview:    menu View > Show Markdown Preview; id=markdownPreviewWebView; role AXWebArea
Go to Line:    menu Edit > Go to Line…; id=goToLineField; id=positionLabel
View toggles:  menu View > {Show Sidebar, Show Markdown Toolbar, Show Line Numbers, Show Invisibles,
               Rainbow Brackets, Show Hidden Files, Reveal Active File in Sidebar,
               Auto-Show Preview for Markdown, Wrap Lines}
Status bar:    id=positionLabel, id=documentStatsLabel, id=modeLabel (INS/OVR), id=columnModeLabel;
               menu View > {Show Status Bar, Show Word Count}
Sidebar:       menu View > Show Sidebar; id=sidebarOutline; id=sidebarRow:<name>; doubleClick opens
Language/enc:  id=languageButton, id=encodingButton → AXMenuItem list
Overwrite:     keyPress insert; id=modeLabel (click toggles); ctrl+home
Word wrap:     menu View > Wrap Lines; status title "Wrap: Off"/"Wrap: On"
Zoom:          menu View > {Zoom In, Zoom Out, Actual Size}
Settings:      keyPress cmd+, → Settings window; id=settings.<key> (e.g. settings.showLineNumbers,
               settings.wrapLines, settings.showStatusBar); press to toggle

## Feature inventory to consider showing (from README)
Editing core:  native tabs, syntax highlighting (70+ langs, auto-detect), line numbers, word wrap,
               auto-indent + bracket assist, rainbow brackets, whitespace hygiene + show invisibles,
               PC-nav keys / overwrite mode
Find/nav:      Find & Replace (regex, match-case, live count, $1), Find in All Tabs, Go to Line
Transforms:    sort lines, change case, column (block) editing (BLK pill)
Markdown:      rendered GFM preview (WKWebView), formatting toolbar, native Markdown printing
Files/sidebar: multi-root sidebar browser, Recent Files pane, session restore, reopen at size/pos,
               drag & drop to open
Status bar:    Ln/Col, word/line/char count, language, encoding, line ending, wrap, INS/OVR + BLK pills,
               manual language select, encoding/line-ending control
Robustness:    encoding detection, reload-on-external-change, Preferences (⌘,)
