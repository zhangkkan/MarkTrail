# 开发与发布检查

## 本机开发

1. 在 macOS 14 或更新系统安装 Xcode Command Line Tools、Node.js 和 npm。
2. 执行 `npm ci --ignore-scripts --no-audit --no-fund`，然后运行 `./build.sh`。
3. 在已登录的 macOS 图形会话中运行 `bash Tests/run.sh`。测试用临时目录、独立历史和独立剪贴板，不需要打开私人文档。
4. 使用测试文档检查 Finder 双击、拖放、中文输入法、深浅色、保存提示、外部并发修改和图片粘贴。提交问题时请包含系统版本、芯片、复现步骤及脱敏后的最小 Markdown。

## 代码结构

| 目录 | 内容 |
| --- | --- |
| Sources | AppKit 菜单与窗口、SwiftUI 侧栏、历史、文件监听、保存和 WebKit 通信 |
| Web | 阅读页、编辑页与样式，阅读页独立加载 |
| scripts | 编辑器入口、实时排版、表格与图表组件、图标和构建辅助脚本 |
| Tests | Swift 历史测试与 WebKit 集成测试 |

不要直接改动 dist 中的打包文件。新增源码时同步检查构建脚本、测试入口和源码包白名单。普通迭代保持版本号，准备发版时再统一调整。

## 发布前检查

- 确认源码包和应用包都包含 [GPL 3.0 许可证](LICENSE)。发布应用时一并提供该构建对应的完整源码和构建脚本。检查 [第三方声明](THIRD_PARTY.md) 与 [CHANGELOG.md](CHANGELOG.md)。
- 本地打包验证：运行 `./build.sh --universal && ./scripts/package-release.sh vX.Y.Z`，将自动生成通用二进制 `.dmg`、`.zip`、源码包、`SHA256SUMS.txt` 与可直接放入 Tap 的 `dist/marktrail.rb`。
- GitHub Actions 自动发版：更新 `Info.plist` 版本号与 `CHANGELOG.md` 后推送形如 `v1.3.0` 的 Tag（`git tag v1.3.0 && git push origin v1.3.0`），`.github/workflows/release.yml` 会自动构建 Universal Binary 并创建 GitHub Release。
- Homebrew Tap 自动同步（可选）：创建公开仓库 `zhangkkan/homebrew-tap`（含 `Casks/` 目录），并在本仓库 Settings → Secrets 中配置拥有该 Tap 仓库写权限的 `HOMEBREW_TAP_TOKEN`，此后每次发版会自动更新 `Casks/marktrail.rb`；未配置时也可直接从 Release 附件下载 `marktrail.rb` 手动提交。
- 运行 `./scripts/source-release.sh` 生成源码压缩包。它只收录清单中的普通文件，检查常见绝对路径、密钥格式和依赖下载域名。仍需人工检查正文、截图和演示文档。不要直接压缩工作目录。
- 如使用 Git，单独核对已暂存文件、旧提交、作者姓名与邮箱、远端地址。不要提交阅读历史、客户文档、私人截图、证书、密钥、缓存、应用备份或测试日志。
- 在干净目录解压后重新构建并跑测试。当前脚本和 CI 生成 ad hoc 签名的应用；若后续需要免 Gatekeeper 提示，需另行配置 Developer ID 签名与 Apple 公证。
