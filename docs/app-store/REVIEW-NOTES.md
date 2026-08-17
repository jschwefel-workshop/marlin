# Marlin — App Review Information (Notes field)

Paste the block below into **App Store Connect → your version → App Review Information →
Notes**. It answers Guideline 2.1's standard new-app information request up front (items 2–7).
Item 1 (a screen recording) is NOT a Notes item — it is supplied as a **Resolution Center
reply / attachment**; see RESUBMIT below.

Every value here is a fact about marlin. Update only if the app changes.

---

## Paste-me (Notes field)

```
Marlin is a native macOS text and Markdown editor. It runs entirely on-device, offline,
with no account, no sign-in, no in-app purchases, no ads, no tracking, and no network
requests of its own. There is nothing to log into and no gated content — every feature is
available immediately on launch.

Devices/OS tested before submission: Mac (Apple Silicon and Intel, universal build),
macOS 26.5.2 (Tahoe) — the latest macOS at submission.

What it does / who it's for: Marlin is a fast, native code and Markdown editor for developers,
writers, and anyone editing plain-text or Markdown files on the Mac. Core features: syntax
highlighting for many languages, a live GitHub-Flavored Markdown preview with native Markdown
printing, regex find & replace, a folder sidebar, column (block) editing, and a live word
count. It solves the problem of a lightweight, truly native (non-Electron) editor that opens
instantly and handles Markdown out of the box.

How to set up and access the main features: No setup, credentials, or configuration required.
Launch the app; it opens a new document. Open any text/Markdown file via File > Open or drag a
file onto the window. For the Markdown preview, open a .md file (or set the language to
Markdown) and the live preview appears beside the text. All features are reachable from the
menu bar and toolbar with no login. A sample file is included with this submission for
convenience.

External services, tools, or platforms used for core functionality: None. Marlin uses no data
providers, authentication services, payment processors, AI services, analytics, or any
external/backend service. It is a self-contained offline application. (It bundles open-source
libraries for syntax highlighting and Markdown parsing; these run on-device and make no
network calls. They are listed in THIRD-PARTY-LICENSES.md in the app's source repository.)

Regional differences: None. Marlin functions identically in all regions. It has no
region-specific features, content, pricing beyond Free, or availability restrictions.

Regulated industry / protected third-party material: Not applicable. Marlin is a general-
purpose text editor. It does not operate in a regulated industry and includes no protected
third-party material requiring authorization.
```

---

## RESUBMIT checklist (after a Guideline 2.1 rejection)

1. **Screen recording** — record on a physical Mac running the latest macOS, starting with
   launching Marlin, then walk the core flow: open a file, edit text, show syntax highlighting,
   open a Markdown file and show the live preview, do a find & replace, show the folder
   sidebar and block editing. Marlin has NO login / IAP / permission prompts / UGC, so none of
   those need to appear. Keep it short and continuous.
2. Paste the Notes block above (fill the macOS version).
3. Attach a **sample file** (e.g. a small `.md`) so the reviewer has content to open.
4. Reply in **Resolution Center** with the recording + the answers, then resubmit.
