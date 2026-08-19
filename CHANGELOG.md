# Changelog

All notable changes to Marlin are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/), and the project adheres to
[Semantic Versioning](https://semver.org/).

## [1.0.0] — 2026-08-16

The first public release of Marlin — a fast, native macOS text editor for code,
plain text, and Markdown, built with AppKit. No Electron, no plugins, no
heavyweight runtime.

### Editing
- Syntax highlighting for 70+ languages, auto-detected from the file extension
  and shebang lines.
- Light/dark syntax themes that follow the system appearance.
- Line numbers, soft word wrap, auto-indent, and auto-closing brackets.
- Rainbow brackets — matching pairs colored by nesting depth, with the caret's
  enclosing pair emphasized.
- Text-size zoom, Show Invisibles, and strip-trailing-whitespace-on-save.
- Overwrite mode with a block caret; PC-style Home/End navigation keys.

### Markdown
- Live GitHub-Flavored Markdown preview in a native web view — tables, fenced
  code blocks, task lists, headings, blockquotes, autolinked URLs.
- A one-click formatting toolbar for Markdown files.
- Native Markdown printing, drawn natively rather than as a web-page screenshot.

### Find & navigate
- Regex find & replace with match-case and capture-group replacement.
- Find in All Tabs — search every open document at once.
- Go to Line.

### Power tools
- Column (block) editing — select a vertical rectangle and type, delete, or
  copy across many rows at once.
- Sort Lines and Change Case.
- A live word / line / character count in the status bar.

### Files & sessions
- An optional multi-root folder sidebar with a Recent Files pane.
- Native window tabs; drag files in from Finder to open them.
- Session restore, and windows reopen at their last size and position.
- Faithful encoding handling (UTF-8/16/32, BOM-aware) and LF/CRLF line endings.

### Privacy
- Runs in the macOS App Sandbox and collects no data of any kind.
- Free and open source under the Apache License 2.0.

[1.0.0]: https://github.com/jschwefel-workshop/marlin/releases/tag/v1.0.0
