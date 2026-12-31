<div align="center">
  <img src="./docs/icon.png" width="76" alt="">
  <h1>MarkTrail</h1>
  <p><strong>A native Markdown reader and editor for macOS</strong></p>
  <p>Edit formatted documents directly and find files from across your Mac in one sidebar.</p>
  <p><a href="https://github.com/zhangkkan/MarkTrail/releases">Download for macOS</a> · macOS 14+ · <a href="LICENSE">GPL-3.0-only</a> · <a href="README.md">简体中文</a></p>
</div>

![MarkTrail showing the live editor and reading history sidebar](docs/screenshots/live-edit.png)

## Reading, live editing, and source editing

Files open in reading mode by default. Press **⌘2** to edit the formatted document directly. Move the cursor into a bold word to reveal the Markdown asterisks. Move away and the markers disappear.

| Mode | Shortcut | Features |
| --- | --- | --- |
| Read | ⌘1 | Read formatted Markdown and see updates when another app changes the file |
| **Live edit (WYSIWYG)** | **⌘2** | Edit table cells, check off tasks, paste screenshots, and preview Mermaid diagrams as you type |
| Source | ⌘3 | Inspect links, indentation, and code with line numbers and syntax highlighting |

Both editing modes share the same draft, cursor position, and undo history. Press ⌘S to save to the original file. If the file has changed on disk, MarkTrail keeps your draft and flags the conflict.

## One reading history across folders

A repository’s `README.md`, a guide in Downloads, and a troubleshooting note in a temporary folder all appear in the same sidebar once you open them in MarkTrail. **Files stay in place. No import required.**

- Browse by date, sort by frequency, or star frequently used documents to pin them.
- Search by title, filename, or path. Titles and parent folders distinguish files with identical names.

![Reading mode with documents from different folders grouped by date](docs/screenshots/reader-light.png)

History stays on your Mac. It stores paths, titles, opening dates, open counts, and stars. Removing an entry leaves the original file untouched.

## Installation

Download the universal DMG for Apple Silicon and Intel Macs from [GitHub Releases](https://github.com/zhangkkan/MarkTrail/releases). Drag MarkTrail into Applications.

To set MarkTrail as your default reader, select a `.md` file in Finder, press ⌘I, select MarkTrail under **Open with**, then click **Change All**.

<details>
<summary>Build from source</summary>

Requires macOS 14+, Xcode Command Line Tools, Node.js, and npm.

```sh
git clone https://github.com/zhangkkan/MarkTrail.git
cd MarkTrail
npm ci --ignore-scripts --no-audit --no-fund
./build.sh
open -a "$PWD/dist/MarkTrail.app" README.md
```

</details>

[Development](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [Roadmap](ROADMAP.md) · [Third-party notices](THIRD_PARTY.md)
