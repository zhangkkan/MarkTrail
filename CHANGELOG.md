# Changelog

All notable changes to MarkTrail will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.3.0] - 2026-12-31

### Added
- **In-Page Find (`⌘F` / `⌘G` / `⇧⌘G`)**: Floating search bar with live match highlighting and navigation in both Reading and Editing modes.
- **Document Outline (`⇧⌘O`)**: Popover table of contents extracted from document headings with smooth jump-to-section support.
- **Reading Mode Code Copy & Image Lightbox**: Hover-to-copy button on code blocks and click-to-zoom lightbox for local images and Mermaid diagrams.
- **Zoom Controls (`⌘+` / `⌘-` / `⌘0`)**: Native WebKit page zoom persisted across sessions and synced across windows.
- **Native Multi-Window Support (`⌘N`)**: Open multiple Markdown documents side by side with a shared real-time history store, cascading window placement, and "Open in New Window" from the sidebar and toolbar menu.
- **Scroll Position Memory**: Remembers each document's reading scroll offset during a session.
- **Safe GitHub HTML & Alerts**: Sanitized rendering for common GitHub README HTML (`<div align="center">`, `<details>`, `<kbd>`, local `<img>` dimensions), offline `shields.io` badge rendering, GitHub Alerts (`[!NOTE]` / `[!TIP]` / `[!IMPORTANT]` / `[!WARNING]` / `[!CAUTION]`), and horizontal-scroll table wrappers.
- **Release & Distribution**: Universal Binary (`arm64` + `x86_64`) build mode (`./build.sh --universal`), `scripts/package-release.sh` (`.dmg`, `.zip`, source zip, `SHA256SUMS.txt`, Homebrew Cask formula), GitHub Actions CI & Release workflows, `ROADMAP.md`, and Issue/PR templates.
- **Bilingual Documentation**: Polished Chinese `README.md` with full English `README.en.md` and sanitized Retina screenshots.
- **License**: Adopted GNU GPL v3.0 (`GPL-3.0-only`) and bundled license notices in app and source releases.

### Changed
- Redesigned the top chrome into a compact 42pt single-row unified titlebar with folder/file breadcrumb, mode switcher, outline popover, and `⋯` overflow menu.
- Clicking relative links to non-Markdown local files now reveals them in Finder instead of failing silently.

### Fixed
- Fixed sidebar pin star icon not lighting up immediately when dynamically toggling pin status, and expanded the star button's click target to 24×24.

## [1.2.0] - 2026-12-31

### Added
- Initial public release of MarkTrail for macOS 14+.
- Native AppKit/SwiftUI window with local reading history, search, pinning, recency/frequency sorting, and missing-file cleanup.
- Offline Markdown rendering (`markdown-it`, `highlight.js`, `Mermaid`) with automatic reload on disk changes.
- On-demand CodeMirror 6 Live Editing (`⌘2`) and Source Editing (`⌘3`) with shared undo history, inline tables, image pasting to `assets/`, and conflict-safe UTF-8 saving.
- Integrations for Finder, QSpace Pro, VS Code, Terminal, and Vim.
