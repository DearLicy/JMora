# GitHub 仓库配置

## 当前远端

- 仓库：[DearLicy/JMora](https://github.com/DearLicy/JMora)
- 默认分支：`main`
- Web 预览：[dearlicy.github.io/JMora](https://dearlicy.github.io/JMora/)
- Pages 构建方式：GitHub Actions workflow
- 可见性：Public

## 工作流

| 工作流 | 触发 | 作用 |
| --- | --- | --- |
| `CI` | push `main` / PR / 手动 | format、analyze、test、Android/Web；`main`/手动再构建 Windows/macOS 预览 |
| `Deploy Web` | push `main` / 手动 | 构建 `build/web` 并部署 GitHub Pages |
| `Release` | `v*` tag / 手动 | Android、Web、Windows、macOS、可选 unsigned iOS、SHA-256 和 GitHub Release |
| `Dependency Review` | PR | 检查高危依赖变化 |
| `Deploy Web Relay` | 手动 | 可选部署 Cloudflare Web CORS 中继 |
| `Publish announcement` | 手动 | 更新 `assets/data/announcements.json` 并提交到 `main` |

`CI` 的 Android job 会生成 **debug-signed fallback** APK，仅用于证明 Flutter/Gradle/Android 构建链可用，不应当作正式商店包。正式签名由 `Release` 工作流读取 Secrets 后完成。

## 已配置的仓库设置

- GitHub Actions 已启用，默认 `GITHUB_TOKEN` 权限为只读。
- GitHub Pages 使用 `workflow` source，已由 `Deploy Web` 成功部署。
- Dependency Graph 和 Dependabot security updates 已启用；Dependency Review 已验证可读取 PR 依赖差异。
- Web CORS 中继变量 `JM_WEB_RELAY_URL` 是可选回退，用于 Pages/Release Web 构建；正常 Web 直连支持 CORS 的 APP 线路。
- 允许 Squash merge 和 Rebase merge，禁止 Merge commit；合并后自动删除分支。
- Issue 模板、PR 模板、CODEOWNERS、安全策略、贡献指南和行为准则均已提交。
- Dependabot 每周检查 GitHub Actions、Gradle 和 pub 依赖，并会生成分组 PR。

## 分支保护

`main` 已配置 branch protection：

- PR 需要 `Analyze & Test`、`Android build`、`Web build`、`Dependency Review` 通过；桌面构建在 `main` push 或手动 CI 中执行；
- 要求分支在合并前保持最新；
- 禁止 force push 和删除分支；
- 要求线性历史；
- 要求 PR conversation 解决后合并；
- 仓库 owner 保留管理员应急直推能力，普通贡献者仍按保护规则合入。

仓库已开启 auto-merge 和 update branch；如需强制多人审核，可添加 collaborator 后开启 required approvals。

## Release secrets

Android 正式签名是可选配置。未配置 `ANDROID_KEYSTORE_BASE64` 时，Release 仍会构建 APK，但会使用 debug signing，并在构建日志中产生 warning。

在 **Settings → Secrets and variables → Actions** 添加以下 Secrets：

- `ANDROID_KEYSTORE_BASE64`: keystore 的 Base64 文本；
- `ANDROID_STORE_PASSWORD`: keystore store password；
- `ANDROID_KEY_PASSWORD`: key password；
- `ANDROID_KEY_ALIAS`: key alias。

本地生成 keystore 后不要提交 `.jks`、`.keystore`、`key.properties` 或签名密码。`.gitignore` 已排除这些文件；本地字段示例见 [`android/key.properties.example`](../android/key.properties.example)。

## 发布流程

```bash
git tag v0.2.0
git push origin v0.2.0
```

也可以在 Actions 页面手动运行 `Release` 并填写 tag。工作流会校验 tag 格式，生成：

- `JMora-v0.2.0-android.apk`
- `JMora-v0.2.0-web.zip`
- `JMora-v0.2.0-windows.zip`
- `JMora-v0.2.0-macos.zip`
- `JMora-v0.2.0-unsigned.ipa`（iOS runner 成功时）
- 每个产物的 `.sha256`
- `SHA256SUMS.txt`
- `BUILD_INFO-android.txt` / `BUILD_INFO-web.txt` / `BUILD_INFO-windows.txt` / `BUILD_INFO-macos.txt` / `BUILD_INFO-ios.txt`

## Pages 路径

Pages workflow 使用项目路径 `/<repository-name>/` 作为 `--base-href`。若绑定自定义域名或部署到根路径，需要同步修改 `.github/workflows/pages.yml`。

## Web 中继

Web 版默认不需要中继。开始使用前无需额外配置；只有官方直连线路在你的网络下全部不可用时，才按 [`WEB_CORS_RELAY.md`](WEB_CORS_RELAY.md) 部署 `relay/worker.mjs`，并把 Worker URL 写入仓库变量 `JM_WEB_RELAY_URL`。原生端不需要该配置。
