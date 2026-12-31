# Changelog

All notable changes to MarkTrail will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-12-31

### Added
- **Native macOS Reader & Local History**: Native AppKit/SwiftUI single-row unified titlebar and sidebar with local reading history, search, pinning, recency/frequency sorting, 7-day stats, and missing-file cleanup.
- **Native Multi-Window Support (`⌘N`)**: Open multiple Markdown documents side by side with a shared real-time `HistoryStore`, cascading placement, and "Open in New Window" from the sidebar and toolbar menu.
- **Rich Offline Rendering**: Offline Markdown rendering (`markdown-it`, `highlight.js`, `Mermaid`) with automatic reload on disk changes, sanitized safe GitHub HTML (`<div align="center">`, `<details>`, `<kbd>`, local `<img>` dimensions), offline `shields.io` badge rendering, GitHub Alerts (`[!NOTE]` / `[!TIP]` / `[!IMPORTANT]` / `[!WARNING]` / `[!CAUTION]`), and horizontal-scroll table wrappers.
- **Reading Essentials**: In-page find (`⌘F` / `⌘G` / `⇧⌘G`), document outline popover (`⇧⌘O`), reading-mode code block copy button, click-to-zoom lightbox for images & Mermaid diagrams, persisted page zoom (`⌘+` / `⌘-` / `⌘0`), and session scroll position memory.
- **On-Demand Dual Editing Modes**: CodeMirror 6 Live Editing (`⌘2`) and Source Editing (`⌘3`) with shared undo history, inline editable tables, clipboard image pasting to `assets/`, live Mermaid preview, and conflict-safe UTF-8 saving.
- **macOS Integrations**: Quick handoff to Finder, QSpace Pro, VS Code, Terminal, and Vim.
- **Universal Binary & Automated Releases**: `arm64` + `x86_64` Universal Binary (`./build.sh --universal`), DMG/ZIP/source packaging (`scripts/package-release.sh`), Homebrew Cask template, GitHub Actions CI & Release workflows, bilingual `README.md` / `README.en.md`, `ROADMAP.md`, and GPL-3.0-only license.
