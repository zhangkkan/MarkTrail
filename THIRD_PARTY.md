# 第三方依赖

所有 Web 资源均在构建时从本地 npm 依赖打包。首次构建需访问 npm，运行时无需 CDN。下表依据当前安装包元数据整理，精确版本见 [package-lock.json](package-lock.json)。

| 组件 | 用途 | 包声明的许可 |
| --- | --- | --- |
| markdown-it | 阅读模式 Markdown 渲染 | MIT |
| @highlightjs/cdn-assets | 阅读及实时代码着色 | BSD-3-Clause |
| Mermaid | 阅读及实时图表渲染 | MIT |
| CodeMirror 6、@lezer/highlight | 源码编辑、交互组件及语法分析 | MIT |
| esbuild | 构建时合并编辑器脚本 | MIT |

构建脚本将直接依赖的许可文件放到应用包的 `Contents/Resources/Licenses/`。其中的 `ThirdPartyNotices.txt` 由 [scripts/notices.mjs](scripts/notices.mjs) 收集锁文件对应的已安装依赖，包括部分未进入最终产物的包，不含 esbuild 构建工具。发布二进制前还应核对预构建 JavaScript 内嵌组件的声明和最终分发内容。MarkTrail 自身采用 [GPL-3.0-only](LICENSE)，第三方组件的许可证见上表和随包声明。

VS Code、QSpace Pro、Terminal 和 Vim 通过系统调用或本机应用打开。MarkTrail 不分发这些程序，QSpace Pro 图标从本机已安装的应用读取。
