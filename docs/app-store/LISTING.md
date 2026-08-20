# Marlin — Mac App Store Listing Copy

Draft metadata for the App Store Connect listing. Free app, Developer Tools
category. Fill these into App Store Connect when the account is live.

---

## Name (30 char max)

`Marlin: Text & Markdown Editor`

*(29 chars — ASCII. "Marlin" was already taken on the App Store 2026-08-13, so this is
the store listing name. The app stays "Marlin" everywhere else — bundle id, in-app,
direct download. The `&` is fine in the App Store NAME field; note it would be
rejected in the App ID *Description* field, which is a different field.)*

## Subtitle (30 char max)

`Native code & Markdown editor`

*(29 chars. Leads with the differentiated hook — a native Mac editor that does
Markdown. Alternates: "Native editor, built-in Markdown" (31 — 1 over, trim) ·
"Markdown & code, natively" (25).)*

## Promotional Text (170 char max — editable anytime without review)

`A true macOS-native editor with built-in live Markdown preview — no Electron, no
plugins. Plus syntax highlighting, regex find, a folder sidebar, and column editing.`

*(≈165 chars. "Native" describes the APP (AppKit, not Electron) — true. "Built-in
live Markdown preview" — true. Does NOT claim the preview's internals are native
(it renders via a system web view, like every MD editor); we don't lie about that.)*

## Keywords (100 char max, comma-separated, no spaces needed)

`markdown,markdown editor,text editor,code editor,syntax highlighting,native,preview,programmer,regex,notes`

*(Markdown pushed to the front — it's the lead hook. ≈100 chars; verify exact count
in App Store Connect and trim "notes"/"regex" first if over.)*

## Description (4000 char max)

```
Marlin is a fast, native macOS text editor for code, plain text, and Markdown —
built with AppKit so it feels like it belongs on the Mac. No Electron, no plugins
to install, no heavyweight runtime. Just a real Mac app that opens instantly and
handles Markdown out of the box.

MARKDOWN, BUILT IN
• A live preview of your Markdown, right beside your text — full GitHub-Flavored
  Markdown: tables, fenced code blocks, task lists, headings, blockquotes, and
  autolinked URLs. Find within the preview highlights matches as you go.
• A one-click formatting toolbar for Markdown files.
• Native Markdown printing — the printed page is drawn natively (custom code
  panels, bordered tables, heading rules), not a screenshot of a web page.
• Open a .md file straight into the preview, or toggle it anytime.

EDITING
• Syntax highlighting for 70+ languages, auto-detected (and from shebang lines).
• Light/dark themes that follow your system appearance.
• Line numbers, soft word wrap, auto-indent, and auto-closing brackets.
• Rainbow brackets — matching pairs colored by depth, with the caret's pair
  emphasized.
• Text-size zoom (⌘+/⌘−/⌘0 or ⌥-scroll), Show Invisibles, and
  strip-trailing-whitespace-on-save.

FIND & NAVIGATE
• A real regex find & replace bar with match-case and capture-group replacement.
• Find in All Tabs — search every open document at once and jump to a result.
• Go to Line.

POWER TOOLS
• Column (block) editing — select a vertical rectangle and type, delete, or
  copy across many rows at once. Great for tidying aligned terminal output.
• Sort Lines and Change Case.
• A live word / line / character count in the status bar.

FILES & SESSIONS
• An optional multi-root folder sidebar with a Recent Files pane.
• Native window tabs; drag files in from Finder to open them.
• Reopens your last session and remembers your window's size and position.
• Faithful encoding handling (UTF-8/16/32, BOM-aware) and LF/CRLF line endings.

Marlin runs in the macOS App Sandbox and collects no data of any kind. It's free
and open source under the Apache License 2.0.
```

## What's New (per-update)

**App Store — v2.10.0 (first store release):**
```
The first Mac App Store release of Marlin — a true macOS-native text editor with
Markdown built in: a live GitHub-Flavored Markdown preview and native Markdown
printing, plus syntax highlighting for 70+ languages, regex find & replace, a
folder sidebar, column (block) editing, and a live word count. No Electron. Runs
sandboxed, collects no data.
```

**Direct download — v2.10.0 changelog (GitHub release notes):**
```
• Fixed a crash when Show Invisibles was on and you scrolled near the end of a long document.
• Page Up / Page Down now move the cursor with the page (⇧ extends the selection).
• Home on a wrapped line now lands at the start of that visual line.
• Find in the rendered Markdown preview now highlights matches (all + current, N of M).
• Also (since 2.9.x): text-size zoom (⌘+/⌘−/⌘0 and ⌥-scroll) and always-highlighted URLs in preview.
```

*(The store "What's New" is intentionally feature-framed for new users; the direct
changelog is fix-framed for existing users. Same version, two audiences.)*

## Support / Marketing URLs

- **Support URL:** `https://github.com/jschwefel-workshop/marlin/issues`
- **Marketing URL:** `https://github.com/jschwefel-workshop/marlin`

## Privacy

- **Privacy nutrition label:** *Data Not Collected.*
- **Privacy policy URL:** `https://jschwefel-workshop.github.io/marlin/privacy/` (GitHub Pages — a clean rendered page; the repo file is `PRIVACY.md`)
  (`PRIVACY.md` is in the repo root — a full, honest zero-data-collection policy:
  states no collection, effective date, GDPR/CCPA/COPPA applicability, changes clause,
  contact. Renders at that URL once the v2.10.0 branch merges to `main`.)
- **Privacy manifest:** `App/PrivacyInfo.xcprivacy` bundled in the app — declares no
  tracking, no collected data, and the two required-reason APIs (`UserDefaults` CA92.1,
  file timestamps 3B52.1). Required by Apple even for no-data apps.

## Category / rating / price

- **Category:** Developer Tools (matches `LSApplicationCategoryType`).
- **Age rating:** 4+.
- **Price:** Free (Tier 0), no in-app purchases.

## Character-count check

| Field | Limit | Draft length |
|-------|-------|--------------|
| Name | 30 | "Marlin: Text & Markdown Editor" (29) |
| Subtitle | 30 | "Native code & Markdown editor" (29) |
| Promo text | 170 | ~165 |
| Keywords | 100 | ~100 (Markdown-led; trim "notes"/"regex" if over) |

*(Verify exact lengths in App Store Connect; trim keywords first if over.)*
