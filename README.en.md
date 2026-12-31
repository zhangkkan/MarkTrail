<div align="center">
  <img src="./docs/icon.png" alt="MarkTrail Icon" width="84" height="84" />
  <h1>MarkTrail</h1>
  <p><strong>A native macOS Markdown reader with local reading history — read immediately, edit on demand.</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2014%2B-117664?style=flat-square" alt="macOS 14+" />
    <img src="https://img.shields.io/badge/Stack-Swift%20%2F%20AppKit%20%2F%20SwiftUI-2563eb?style=flat-square" alt="Swift AppKit SwiftUI" />
    <img src="https://img.shields.io/badge/Privacy-100%25%20Local%20%26%20Offline-0284c7?style=flat-square" alt="100% Local & Offline" />
    <img src="https://img.shields.io/badge/License-GPL--3.0--only-7c3aed?style=flat-square" alt="GPL-3.0-only" />
  </p>

  <p>
    <a href="./README.md">简体中文</a> · <strong>English</strong>
  </p>

  <p>
    <a href="#screenshots">Screenshots</a> •
    <a href="#features">Features</a> •
    <a href="#three-modes">Three Modes</a> •
    <a href="#build-from-source">Build from Source</a> •
    <a href="#history-and-privacy">History &amp; Privacy</a> •
    <a href="#development-and-license">License</a>
  </p>
</div>

---

Open a release note, an AI-generated debugging log, or a repository README straight from Finder and read it cleanly formatted right away. Days later, even if you forget which repo or folder it lived in, find it again by title, filename, or path. Every file stays in its original folder — no vault, no import step, no lock-in.

![MarkTrail Reading Mode (Light)](./docs/screenshots/reader-light.png)

## Screenshots

<table>
  <tr>
    <th align="center">Live Editing (⌘2)</th>
    <th align="center">Source Editing (⌘3)</th>
  </tr>
  <tr>
    <td><img src="./docs/screenshots/live-edit.png" alt="MarkTrail Live Editing Mode" /></td>
    <td><img src="./docs/screenshots/source-edit.png" alt="MarkTrail Source Editing Mode" /></td>
  </tr>
  <tr>
    <th align="center" colspan="2">Dark Mode (follows system appearance across sidebar, typography, syntax highlighting, and Mermaid)</th>
  </tr>
  <tr>
    <td colspan="2"><img src="./docs/screenshots/reader-dark.png" alt="MarkTrail Dark Mode" /></td>
  </tr>
</table>

## Built For

| Workflow | How MarkTrail Helps |
| :--- | :--- |
| **Markdown files scattered across repos and Downloads** | Recall files by recency or open frequency, star favorites, and tell identically named `README.md` files apart by parent folder |
| **Live-updating specs or AI-generated notes** | Reading mode automatically reloads on disk changes; local images, code blocks, GitHub alerts, and Mermaid diagrams render offline |
| **Quick pre-release copy, screenshot, or table edits** | Tweak directly in Live Edit, verify exact characters in Source Edit, and save safely with disk conflict detection |
| **Day-to-day work in external editors and terminals** | Jump straight to Finder, QSpace Pro, VS Code, Terminal, or Vim from the toolbar `⋯` menu or sidebar context menu |

## Features

- **Read First, Lightweight by Design**: Native macOS compact single-row titlebar, sidebar, and **native multi-window (`⌘N`)** with live shared history and zoom sync; CodeMirror 6 is only loaded when you enter an editing mode, with all assets bundled offline.
- **Thoughtful Reading Ergonomics**: In-page find (`⌘F`), document outline popover (`⇧⌘O`), one-click code copy in Reading mode, click-to-zoom lightbox for images & Mermaid diagrams, persisted page zoom (`⌘+` / `⌘-` / `⌘0`), and session scroll memory.
- **Zero-Friction Local Workflow**: Never crawls your disk or moves your files — only tracks files you explicitly open. Missing paths are marked automatically and can be cleaned up in one click.
- **Modern GitHub README Support**: Safely renders an allowlisted GitHub HTML subset (centered hero blocks, `<details>`, `<kbd>`, etc.), renders `shields.io` badges 100% offline, styles GitHub Alerts (`[!NOTE]`, `[!TIP]`, etc.), and wraps wide tables in smooth horizontal scroll containers while blocking scripts and remote image requests.
- **Focused Scope**: Live Edit and Source Edit share drafts, selections, and undo history. Intentionally designed as a local, offline, UTF-8 macOS utility — no cloud sync, collaboration, or knowledge graph.

## Three Modes

| Shortcut | Mode / Action |
| :--- | :--- |
| `⌘1` | **Reading Mode**: Default view on open; distraction-free and auto-refreshes when the file changes on disk |
| `⌘2` | **Live Editing**: Reveals Markdown syntax around the cursor while rendering the rest in place |
| `⌘3` | **Source Editing**: Line numbers, Markdown syntax coloring, and raw characters |
| `⌘N` | **New Window**: Native side-by-side multi-window support with live shared history |
| `⌘F` / `⌘G` / `⇧⌘G` | **In-Page Find**: Live match highlighting and navigation in Reading & Editing modes |
| `⇧⌘O` | **Document Outline**: Popover table of contents to jump smoothly to any heading |
| `⌘+` / `⌘-` / `⌘0` | **Page Zoom**: Zoom in, zoom out, or reset to 100% (persisted & synced across windows) |
| `⌘B` / `⌘I` / `⌘K` | Bold, italic, or link formatting in Live Editing |
| `⌘S` / `⇧⌘S` | Save in place, or Save As a new copy and open it |
| `⌘Z` / `⇧⌘Z` | Undo / Redo (switching modes and external refreshes do not increment open counts) |

### Inserting Content in Live Editing

Click the **＋** button in the titlebar during Live Editing, or type Markdown directly:

- **Images**: Copy a screenshot and press `⌘V` (or choose *Paste Image*). MarkTrail writes a uniquely named PNG into a sibling `assets/` directory and inserts a relative link. Undoing removes the link from the draft without deleting the written image.
- **Tables**: Click any cell to edit inline; navigate with `Tab` / `Enter` (hold `Shift` to move backward), add or remove rows/columns, and align whole columns.
- **Code Blocks**: Wrap selected text or type a fence; pick a language for highlighting or copy the block in one click.
- **Mermaid Diagrams**: Edit any `mermaid` fence and preview updates live below the code after a ~300ms pause, with inline syntax error feedback.

## Build from Source

### Option 1: Prebuilt Universal Binary or Homebrew (Recommended)

- **GitHub Releases**: Download `MarkTrail-v*-universal.dmg` (Apple Silicon + Intel) and `SHA256SUMS.txt` from [Releases](https://github.com/zhangkkan/MarkTrail/releases).
- **Homebrew Cask** (once published to your tap):
  ```bash
  brew tap zhangkkan/tap
  brew install --cask marktrail
  ```

> [!TIP]
> Prebuilt releases are ad-hoc signed rather than Apple notarized. If macOS Gatekeeper blocks first launch, run `xattr -dr com.apple.quarantine /Applications/MarkTrail.app`.

### Option 2: Build Locally

Requires **macOS 14+**, Xcode Command Line Tools (Swift & macOS SDK), and Node.js / npm.

```bash
git clone https://github.com/zhangkkan/MarkTrail.git
cd MarkTrail
npm ci --ignore-scripts --no-audit --no-fund
./build.sh
open -a "$PWD/dist/MarkTrail.app" README.en.md
```

Run `./build.sh --universal` to produce an `arm64 + x86_64` Universal Binary. Network access is only needed for the initial `npm ci` dependency install.

### Set as Default Markdown Reader

1. Drag `dist/MarkTrail.app` into `/Applications`.
2. Select any `.md` file in Finder, press `⌘I`, choose **MarkTrail** under **Open with**, and click **Change All…** (repeat for `.markdown` if desired).
3. You can also drag files onto the window or Dock icon, press `⌘O`, or run `open -a MarkTrail README.en.md`.

## History and Privacy

- **Local History**: Stored at `~/Library/Application Support/MarkTrail/history.json`. Keeps only absolute paths, first H1 titles, first/last opened timestamps, open counts, and pin flags — never document body copies or reading duration. Treat the file as private since paths and titles may contain sensitive names.
- **Search & Cleanup**: Filter history by title, filename, or path; sort by recency or frequency; inspect 7-day stats and prune missing entries (ensure external drives are mounted first). Removing a history entry never deletes the original file.
- **File Watching & Safe Saving**: Checks the active document every ~0.75s and refreshes history availability every ~15s and on app activation. Before writing to disk, MarkTrail verifies the on-disk bytes still match the original snapshot; if modified externally or deleted, your draft is preserved for Save As. Saves UTF-8 while preserving BOM and untouched line endings.
- **Permissions & Security**: Runs without App Sandbox (governed by standard macOS permissions). Reading mode allows only a strictly sanitized HTML subset with offline badge rendering, blocking scripts and remote image fetches by default. Web links open in your default browser; Vim integration requests Automation access to Terminal; VS Code and QSpace Pro are optional.

## Development and License

- **Tests**: Run `bash Tests/run.sh` inside a logged-in macOS graphical session.
- **Docs**: See [ROADMAP.md](ROADMAP.md) for upcoming plans, [CHANGELOG.md](CHANGELOG.md) for release notes, [CONTRIBUTING.md](CONTRIBUTING.md) for build & release checklists, and [THIRD_PARTY.md](THIRD_PARTY.md) for bundled third-party licenses.
- **License**: MarkTrail is licensed under the [GNU General Public License v3.0](LICENSE) (`GPL-3.0-only`). Third-party components retain their respective licenses.

## Quick Tryout

Open this file in MarkTrail to try interactive checklists, syntax highlighting, and Mermaid diagrams:

- [x] Open this README
- [ ] Press `⌘2` to check this item, then press `⌘3` to inspect the raw Markdown

```swift
let document = "MarkTrail"
```

```mermaid
graph LR
  A[Finder] --> B[Read]
  B --> C[Live Edit]
  C <--> D[Source Edit]
  C --> E[Save]
```
