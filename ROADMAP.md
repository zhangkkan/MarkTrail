# Roadmap

MarkTrail aims to stay **fast, local-first, and distraction-free** — a native macOS Markdown reader that remembers where your scattered `.md` files live and lets you edit them on demand without importing them into a vault.

> 中文说明：MarkTrail 坚持「原生轻量、本地离线、不迁移原文件」的定位。下方路线图按优先级列出计划与进展，欢迎通过 [Issues](https://github.com/zhangkkan/MarkTrail/issues) 提交建议或参与 PR。

## Completed

- [x] **Core Reader & History**: Native macOS sidebar, recency/frequency sorting, pinning, auto-reload on disk change, offline Highlight.js & Mermaid.
- [x] **Dual Editing Modes**: On-demand CodeMirror 6 Live Editing (`⌘2`) & Source Editing (`⌘3`), table grid, clipboard image paste, conflict-safe saving.
- [x] **Rich GitHub README Rendering**: Sanitized safe HTML subset, offline `shields.io` badges, GitHub Alerts (`[!NOTE]` / `[!TIP]` / ...), responsive wide tables.
- [x] **Compact Unified Titlebar**: 42pt single-row titlebar with breadcrumb path and overflow menu.
- [x] **P0 Reader Essentials**: In-page find (`⌘F`), reading-mode code copy button, document outline popover (`⇧⌘O`), zoom persistence (`⌘+` / `⌘-` / `⌘0`), image/diagram lightbox, and session scroll memory.
- [x] **Native Multi-Window (`⌘N`)**: Multiple side-by-side windows sharing live history and zoom state.
- [x] **CI / Release / Homebrew Cask**: Universal Binary (`arm64` + `x86_64`), automated GitHub Releases (`.dmg`, `.zip`, source archive, `SHA256SUMS.txt`), and Homebrew Cask formula generation.

## Next Up (P1)

- [ ] **Quick Switcher (`⌘K` / `⌘P`)**: Keyboard-first fuzzy command/history palette to jump across documents without touching the sidebar.
- [ ] **Filter History by Folder / Repo**: Group or filter long history lists by parent project directory.
- [ ] **Persistent Scroll Memory**: Optionally persist last scroll offset across app restarts.

## Planned (P2)

- [ ] **Offline Math Rendering (KaTeX)**: Render `$...$` and `$$...$$` formulas locally for AI-generated notes and technical specs.
- [ ] **One-Click PDF Export**: Export formatted documents (including code highlighting & Mermaid diagrams) via native `WKWebView.createPDF`.
- [ ] **Multi-Line Live Table Cells**: Improve editing ergonomics for wide tables with long cell text or links.
- [ ] **Preferences (`⌘,`) & About Panel**: Lightweight settings (default zoom, article width, optional remote image toggle) and an About window displaying version and GPL-3.0 / third-party licenses.

## Non-Goals (Intentional Boundaries)

To keep MarkTrail lightweight and instantaneous, we intentionally do **not** plan to add:
- Vaults, proprietary databases, or file migration/importing.
- Background full-disk indexing or full-text search across untouched directories.
- Cloud sync, user accounts, or real-time collaboration.
- Bi-directional backlink graphs or heavy plugin marketplaces.
