<div align="center">
  <img src="./docs/icon.png" width="76" alt="">
  <h1>MarkTrail</h1>
  <p><strong>macOS 原生 Markdown 阅读器与编辑器</strong></p>
  <p>直接在排版后的文档中编辑，从同一个侧栏找回散落在不同目录的文件。</p>
  <p><a href="https://github.com/zhangkkan/MarkTrail/releases">下载 macOS 版</a> · macOS 14+ · <a href="LICENSE">GPL-3.0-only</a> · <a href="README.en.md">English</a></p>
</div>

![MarkTrail 的所见即所得编辑界面与阅读历史侧栏](docs/screenshots/live-edit.png)

## 阅读、所见即所得与源码编辑

MarkTrail 默认以阅读模式打开文件。按 **⌘2** 即可在正文中直接编辑。光标移入加粗文字时，Markdown 标记会展开。移开后，文字恢复为排版效果。

| 模式 | 快捷键 | 功能 |
| --- | --- | --- |
| 阅读 | ⌘1 | 查看排版后的文档，文件在外部修改后自动刷新 |
| **所见即所得** | **⌘2** | 直接编辑表格、勾选任务、粘贴截图，实时预览 Mermaid 图表 |
| 源码 | ⌘3 | 查看带行号和语法高亮的 Markdown，精确调整链接、缩进和代码 |

两种编辑模式共享草稿、光标位置和撤销记录。按 ⌘S 保存到原文件。若磁盘上的内容已变化，MarkTrail 会保留草稿并提示冲突。

## 跨目录阅读历史

项目仓库里的 `README.md`、下载目录里的技术文档、临时目录里的排查记录，只要用 MarkTrail 打开过，就会出现在同一个侧栏里。**文件留在原处，无需导入。**

- 按时间浏览，或按打开频次排序，常用文档可加星置顶。
- 按标题、文件名或路径搜索。遇到同名文件，可通过标题和所在目录区分。

![阅读模式下，左侧按时间分组展示不同目录中的文档](docs/screenshots/reader-light.png)

历史仅保存在本机，记录文件路径、标题、打开时间、次数和星标状态。移除记录不会删除原文件。

## 安装

从 [GitHub Releases](https://github.com/zhangkkan/MarkTrail/releases) 下载适用于 Apple Silicon 和 Intel Mac 的通用版 DMG，将 MarkTrail 拖入「应用程序」。

要设为默认阅读器，在 Finder 中选中一个 `.md` 文件，按 ⌘I，在「打开方式」中选择 MarkTrail，然后点「全部更改」。

<details>
<summary>从源码构建</summary>

需要 macOS 14+、Xcode Command Line Tools、Node.js 和 npm。

```sh
git clone https://github.com/zhangkkan/MarkTrail.git
cd MarkTrail
npm ci --ignore-scripts --no-audit --no-fund
./build.sh
open -a "$PWD/dist/MarkTrail.app" README.md
```

</details>

[开发指南](CONTRIBUTING.md) · [更新日志](CHANGELOG.md) · [路线图](ROADMAP.md) · [第三方声明](THIRD_PARTY.md)
