# Final pre-record checklist — App Store demo video

Audited offline (no screen driving). Everything in the agent's control is verified
GREEN. The launch-capture behavior of AutoPilot 3.6.3 is ASSUMED working per the
owner's instruction (if it fails, that's an AutoPilot-agent matter, not this repo).

## Verified GREEN (offline)
- [x] Master + all 7 segments + launch setup **lint clean** (launch-demo warns "no
      terminate" — correct, it's an include-only fragment; master supplies terminate).
- [x] Master **regenerated from segments** and current; 85 steps, all ids unique,
      exactly ONE `terminate` as the final step, launch `include`d once.
- [x] No `attach: true` anywhere → AutoPilot launches the app → **launch is on camera**.
- [x] Installed `/Applications/marlin.app` present = **2.10.0 (328)** (what gets filmed).
- [x] Fixtures staged to `/tmp/marlin-ap-*` (sandbox reads /tmp): demo.swift, demo.md,
      demo-cols.txt, folder (s-alpha.txt, s-bravo.txt).
- [x] **Every menu title** the demo uses exists verbatim in `MainMenu.swift`
      (incl. the `…` ellipsis on "Find and Replace…").
- [x] **Every selector** resolves in source: editorTextView, findField, replaceField,
      languageButton, markdownPreviewWebView, sidebarOutline, columnModeLabel;
      mdStyle.bold (dynamic `mdStyle.<action>`), sidebarRow:<name> (dynamic),
      AXButton "All" (replace-all), AXButton "Done" (find close).
- [x] **Fixture content produces visible results**: demo.swift has "greet" ×2
      (replace→"welcome" visibly changes text); demo-cols.txt is unsorted
      (sort ascending visibly reorders alpha→echo); demo.md has 15 rich markers
      (headings/table/code/task-list → substantial preview); folder has s-alpha.txt.
- [x] **No forbidden content**: no login / IAP / account / purchase / permission
      prompts (Marlin has none — matches Apple's item-1 caveat).
- [x] **No blocking dialogs**: no File>Open/Save/Print/Export menu steps that would
      stall on a system panel.
- [x] Accessibility + Screen Recording permissions = OK (`autopilot doctor`).
- [x] Do Not Disturb active (notifications suppressed in a full-display take).

## MUST be true at record time (environmental — owner/agent to ensure)
- [ ] **Marlin NOT running** (else the launch isn't filmed). `RECORD-COMMAND.sh` enforces
      this (pkill + verify) — but it drives the screen, so run only on the owner's go.
- [ ] **Clean desktop**: other visible apps hidden. Currently open: ghostty (this
      terminal), QuickTime Player. In a `--record-display` take these would appear —
      hide them first. (Hiding apps is a screen action → owner's call.)
- [ ] Fixtures freshly staged (RECORD-COMMAND.sh re-stages).

## The one command (in RECORD-COMMAND.sh)
```
autopilot run uitests/demo/marlin-demo.json \
  --record build/appstore-demo.mov --record-display \
  --demo --demo-menu-open --demo-menu-dwell 800
```

## AFTER recording — VERIFY before declaring done (the step that was skipped before)
1. `ffprobe` duration ~150–180s.
2. **Extract frame 0** — it MUST show the desktop with Marlin NOT yet open (launch
   requirement). If Marlin is already open at frame 0, the take FAILS Apple item 1.
3. Spot-check frames across the timeline: each feature result visible, menus render
   with captions.
Only then attach `build/appstore-demo.mov` in ASC → Resolution Center with the
Notes from `docs/app-store/REVIEW-NOTES.md`.
