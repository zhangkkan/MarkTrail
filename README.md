<div align="center">
  <img src="./docs/icon.png" alt="MarkTrail Icon" width="84" height="84" />
  <h1>MarkTrail</h1>
  <p><strong>给散落在 Mac 各处的 Markdown 文件留一份阅读历史，打开即读，按需编辑。</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2014%2B-117664?style=flat-square" alt="macOS 14+" />
    <img src="https://img.shields.io/badge/Stack-Swift%20%2F%20AppKit%20%2F%20SwiftUI-2563eb?style=flat-square" alt="Swift AppKit SwiftUI" />
    <img src="https://img.shields.io/badge/Privacy-100%25%20Local%20%26%20Offline-0284c7?style=flat-square" alt="100% Local & Offline" />
    <img src="https://img.shields.io/badge/License-GPL--3.0--only-7c3aed?style=flat-square" alt="GPL-3.0-only" />
  </p>

  <p>
    <strong>简体中文</strong> · <a href="./README.en.md">English</a>
  </p>

  <p>
    <a href="#界面预览">界面预览</a> •
    <a href="#核心特性">核心特性</a> •
    <a href="#三种模式">三种模式</a> •
    <a href="#从源码运行">从源码运行</a> •
    <a href="#历史与隐私">历史与隐私</a> •
    <a href="#开发与许可">开发与许可</a>
  </p>
</div>

---

从 Finder 打开一份提测说明、一段 AI 生成的排查记录或仓库里的 README，直接看到排版后的内容。几天后，即使想不起文件放在哪个项目，也能用标题、文件名或路径找回来。文件始终留在原目录，无需导入或创建资料库。

![MarkTrail 阅读模式（浅色）](./docs/screenshots/reader-light.png)

## 界面预览

<table>
  <tr>
    <th align="center">实时编辑（⌘2）</th>
    <th align="center">源码编辑（⌘3）</th>
  </tr>
  <tr>
    <td><img src="./docs/screenshots/live-edit.png" alt="MarkTrail 实时编辑模式" /></td>
    <td><img src="./docs/screenshots/source-edit.png" alt="MarkTrail 源码编辑模式" /></td>
  </tr>
  <tr>
    <th align="center" colspan="2">深色模式（跟随系统外观自动切换侧栏、正文、代码高亮与 Mermaid 图表）</th>
  </tr>
  <tr>
    <td colspan="2"><img src="./docs/screenshots/reader-dark.png" alt="MarkTrail 深色模式" /></td>
  </tr>
</table>

## 适合哪些工作

| 使用场景 | MarkTrail 能做什么 |
| :--- | :--- |
| **临时文档散落在多个仓库和下载目录** | 按日期或打开频次回找、星标置顶常用文件，区分不同项目的同名 README |
| **看 AI 工具或同事不断更新的说明** | 阅读模式自动跟随文件变化，本地图片、代码高亮、GitHub 提示框与 Mermaid 均在应用内离线渲染 |
| **提测前改两行文案、补截图或调表格** | 在实时编辑里直接修改，切到源码检查 Markdown，写盘前自动检测冲突再保存原文件 |
| **日常开发使用专门的编辑器和终端** | 从顶栏 `⋯` 菜单或侧栏右键直接跳转 Finder、QSpace Pro、VS Code、终端或 Vim |

## 核心特性

- **打开即读，极致轻量**：原生 macOS 单行紧凑顶栏与侧边栏，支持**原生多窗口（`⌘N`）**实时共享阅读历史与缩放比例；仅在进入编辑模式时按需载入 CodeMirror 6，所有渲染资源随应用本地打包。
- **高效阅读体验**：支持页内查找（`⌘F`）、文档大纲跳转（`⇧⌘O`）、阅读模式代码块一键复制、图片与 Mermaid 图表点击放大（Lightbox）、字号缩放记忆（`⌘+` / `⌘-` / `⌘0`）以及文档滚动位置记忆。
- **保留原有工作流**：不扫描全盘建索引，不迁移文件，只记录你打开过的路径。移动文件后旧路径会标注失效，可一键清理。
- **现代 GitHub README 友好**：阅读模式支持安全 HTML 子集（居中头图、`<details>`、`<kbd>` 等）、离线渲染 shields.io 徽章、GitHub Alerts（`[!NOTE]`/`[!TIP]` 等）与横向滚动宽表，默认禁用脚本与远程图片请求。
- **按需编辑与清晰边界**：实时编辑与源码编辑共享草稿、选区与撤销历史。定位为本机、离线、UTF-8 的轻量化工具，不包含云同步、协作或知识图谱。

## 三种模式

| 快捷键 | 功能 |
| :--- | :--- |
| `⌘1` | **阅读模式**：每次打开文件默认进入，无编辑干扰，自动跟随磁盘变更 |
| `⌘2` | **实时编辑**：光标附近展开 Markdown 标记，其余内容按排版显示 |
| `⌘3` | **源码编辑**：显示行号、语法着色与原始 Markdown 标记 |
| `⌘N` | **新建窗口**：原生多窗口并排对照阅读，共享实时历史记录 |
| `⌘F` / `⌘G` / `⇧⌘G` | **页内查找**：阅读与编辑模式均支持实时高亮与上/下一个跳转 |
| `⇧⌘O` | **文档大纲**：弹出标题目录，一键平滑跳转至指定章节 |
| `⌘+` / `⌘-` / `⌘0` | **页面缩放**：放大、缩小或重置为 100%（跨窗口同步并自动记忆） |
| `⌘B` / `⌘I` / `⌘K` | 实时编辑中添加粗体、斜体或链接 |
| `⌘S` / `⇧⌘S` | 保存原文件，或另存为新文件并打开副本 |
| `⌘Z` / `⇧⌘Z` | 撤销或重做（切换模式与自动刷新均不增加阅读次数） |

### 在实时编辑里插入内容

进入实时编辑后，点击顶栏 **＋** 菜单，或直接键入 Markdown 语法：

- **图片**：复制截图后按 `⌘V` 或点「粘贴图片」，应用将 PNG 写入文档同级 `assets/` 并插入相对链接。撤销只移除草稿中的链接，已写入图片保留。
- **表格**：点击单元格直接修改，`Tab` 横向移动、`Enter` 纵向移动，配合 `Shift` 反向移动；支持一键增删行列与整列对齐。
- **代码块**：选择文字插入代码块或直接输入围栏，支持切换语言高亮与一键复制。
- **Mermaid 图表**：编辑 `mermaid` 代码围栏，停顿约 300 毫秒后在下方实时预览；语法错误给出提示，修正后自动重绘。

## 从源码运行

### 方式一：下载预编译版本或 Homebrew（推荐）

- **GitHub Releases**：前往 [Releases](https://github.com/zhangkkan/MarkTrail/releases) 下载通用二进制安装包 `MarkTrail-v*-universal.dmg`（同时支持 Apple Silicon 与 Intel）及 `SHA256SUMS.txt`。
- **Homebrew Cask**（发布个人 Tap 后可用）：
  ```bash
  brew tap zhangkkan/tap
  brew install --cask marktrail
  ```

> [!TIP]
> 预编译 Release 为本机/CI ad hoc 签名而非 Apple 公证包。若首次打开被 macOS 拦截，执行 `xattr -dr com.apple.quarantine /Applications/MarkTrail.app` 即可。

### 方式二：从源码构建

需要 **macOS 14+**、Xcode Command Line Tools（提供 Swift 与 macOS SDK），以及 Node.js 和 npm。

```bash
git clone https://github.com/zhangkkan/MarkTrail.git
cd MarkTrail
npm ci --ignore-scripts --no-audit --no-fund
./build.sh
open -a "$PWD/dist/MarkTrail.app" README.md
```

如需构建 Apple Silicon + Intel 通用二进制，运行 `./build.sh --universal`。首次安装 npm 依赖需要联网，依赖齐全后即可完全离线构建。

### 设为默认阅读器

1. 将 `dist/MarkTrail.app` 拖入「应用程序」。
2. 在 Finder 中选中任意 `.md` 文件，按 `⌘I`，在「打开方式」中选择 **MarkTrail**，点击「全部更改」（可按需对 `.markdown` 重复）。
3. 也可以直接拖放文件到窗口或 Dock 图标，按 `⌘O` 选文件，或运行 `open -a MarkTrail README.md`。

## 历史与隐私

- **本地历史**：保存在 `~/Library/Application Support/MarkTrail/history.json`，仅记录绝对路径、首个一级标题、首次/最近打开时间、次数与置顶状态，不存正文副本或阅读时长。路径与标题可能含敏感信息，请勿公开该文件。
- **搜索与清理**：搜索框支持按标题、文件名与路径过滤；排序菜单提供篇数与近 7 天统计，并可清理失效记录（清理前请确认外接磁盘已连接）。右键移除记录不会删除原文件。
- **并发与保存保护**：约每 0.75 秒检查当前文件变化、每 15 秒及应用激活时扫描历史路径。保存前比对磁盘原文，检测到外部冲突或删除时保留本地草稿供另存。UTF-8 编码保存并保留 BOM 与未改动行换行符。
- **权限说明**：未启用 App Sandbox，文件访问遵循 macOS 系统权限。阅读模式仅保留安全 HTML 子集并离线渲染常见徽章，默认禁用脚本与远程图片请求；点击网页链接交给系统浏览器。Vim 集成会请求控制「终端」的自动化权限，VS Code 与 QSpace Pro 均为可选集成。

## 开发与许可

- 运行测试：在已登录的 Mac 图形会话中执行 `bash Tests/run.sh`。
- 项目规划与文档：版本规划见 [路线图](ROADMAP.md)，变更记录见 [更新日志](CHANGELOG.md)，构建与发布检查见 [开发指南](CONTRIBUTING.md)，依赖与随包声明见 [第三方声明](THIRD_PARTY.md)。
- 开源协议：MarkTrail 采用 [GNU 通用公共许可证第 3 版](LICENSE)（`GPL-3.0-only`），仅适用第 3 版；第三方组件保留各自许可证。

## 试读示例

在 MarkTrail 中打开本文件即可体验实时勾选、代码高亮与 Mermaid 渲染：

- [x] 打开这份 README
- [ ] 按 `⌘2` 勾选这一项，再按 `⌘3` 查看源码

```swift
let document = "MarkTrail"
```

```mermaid
graph LR
  A[Finder] --> B[阅读]
  B --> C[实时编辑]
  C <--> D[源码编辑]
  C --> E[保存]
```
