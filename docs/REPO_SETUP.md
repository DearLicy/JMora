# GitHub 仓库配置

## Actions

仓库创建并推送到 `main` 后，以下工作流会自动运行：

| 工作流 | 触发 | 作用 |
| --- | --- | --- |
| `CI` | push main / PR / 手动 | format、analyze、test、Web 构建 |
| `Deploy Web` | push main / 手动 | 构建 `build/web` 并部署 GitHub Pages |
| `Release` | `v*` tag / 手动 | Android APK、Web zip、可选 unsigned IPA、自动 GitHub Release |
| `Dependency Review` | PR | 检查高危依赖变化 |

## 必需设置

1. 在仓库 **Settings → Actions → General** 允许 GitHub Actions。
2. 在 **Settings → Pages** 选择 **GitHub Actions** 作为 source。
3. 在 **Settings → Branches** 为 `main` 启用保护：要求 `CI` 通过，禁止直接强推。
4. 在 **Settings → Security** 开启 Dependabot alerts 和 secret scanning（如果账号计划支持）。

## Release secrets

Android 正式签名可选。未配置时 workflow 仍可构建，但 APK 会使用 debug signing。

在 **Settings → Secrets and variables → Actions** 添加：

- `ANDROID_KEYSTORE_BASE64`: keystore 的 Base64 文本；
- `ANDROID_STORE_PASSWORD`: keystore 密码；
- `ANDROID_KEY_PASSWORD`: key 密码；
- `ANDROID_KEY_ALIAS`: key alias。

本地生成 keystore 后不要提交 `.jks` 或 `key.properties`。`.gitignore` 已排除这些文件。

## Release

```bash
git tag v0.2.0
git push origin v0.2.0
```

工作流会生成：

- `JMora-v0.2.0-android.apk`
- `JMora-v0.2.0-web.zip`
- `JMora-v0.2.0-unsigned.ipa`（macOS runner 成功时）
- `SHA256SUMS.txt`

## Pages 路径

当前 Pages workflow 使用项目路径 `/<repository-name>/`。若绑定自定义域名或部署到根路径，请修改 `.github/workflows/pages.yml` 中的 `--base-href`。

## 当前远端状态

本次工作区没有配置 Git remote，因此没有自动创建或推送 GitHub 仓库。创建仓库并添加 remote 后即可使用上述工作流。
