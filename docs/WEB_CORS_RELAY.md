# Web CORS 中继

JMora Web 版默认使用返回 CORS 头的 APP 线路，并避免发送浏览器不允许的 `User-Agent`/`X-Requested-With` 头。封面、画页和视频封面使用浏览器原生 `<img>`，不会经过 Flutter 的 XHR 图片管线，因此图床没有 CORS 头也能正常显示。该组合与 Dramora 的 Web 网络模型一致。

API 线路偶尔会返回 500 或 Cloudflare 挑战，此时浏览器会把该次失败报告为 CORS/连接错误。客户端会丢弃不可解密的挑战页、自动重试并把首个可用线路固定到后续请求；用户界面只显示“线路暂时不可用”，不会再暴露 Dio/CORS 原文。

原生 Android/iOS 不需要中继；Web 优先直连，只有所有直连线路在你的网络下都不可用时才需要 relay。仓库内置 Cloudflare Worker 和本地 Wrangler 配置。

## 部署 Cloudflare Worker

1. 在仓库 **Settings → Secrets and variables → Actions** 添加：
   - `CLOUDFLARE_API_TOKEN`
   - `CLOUDFLARE_ACCOUNT_ID`
2. 手动运行 **Deploy Web Relay** workflow。
3. 记下 Wrangler 输出的 Worker URL，例如：

   ```text
   https://jmora-web-relay.<account>.workers.dev/
   ```

4. 在 **Settings → Secrets and variables → Actions → Variables** 新建：

   ```text
   JM_WEB_RELAY_URL=https://jmora-web-relay.<account>.workers.dev/
   ```

5. 重新运行 **Deploy Web**。工作流会把变量注入 `--dart-define=JM_WEB_RELAY`，Flutter Web 会通过 Worker 请求 API、manifest、封面和画页。未配置该变量时保持纯直连。

## 本地开发

安装 Node.js 20+ 后：

```bash
cd relay
npx --yes wrangler@4 dev --local
```

另开终端运行 Flutter Web：

```bash
flutter run -d chrome --dart-define=JM_WEB_RELAY=http://127.0.0.1:8787
```

也可以使用 `flutter build web --release --dart-define=JM_WEB_RELAY=...` 生成带中继地址的静态站。

## 安全边界

- Worker 只接受 HTTPS 目标，并限制在已知 JM 域名、线路域名和图床后缀；未知图床需要在 `relay/worker.mjs` 的 `DEFAULT_ALLOWED_HOST_SUFFIXES` 或 Worker 的 `ALLOWED_HOSTS` 变量中显式追加。
- Worker 会去掉 `Host`、`Origin`、`Referer`、Cloudflare/代理头，不读取或记录请求体；登录凭据、JWT、AVS 会话和图页不会写入 Worker 存储。
- `X-JM-Session` 只用于 Web 端把已登录的 AVS 会话转发给上游，Worker 会将其转换为 `Cookie: AVS=...` 后立即移除。
- Worker 会把允许的 `Origin` 回显并开启 credentials，避免登录后带 Cookie 的请求被浏览器的“通配符 + credentials”规则拒绝。
- 公开部署时建议把 `wrangler.toml` 的 `ALLOWED_ORIGIN` 固定为 Pages 域名，不要长期使用 `*`。

## 常见问题

**Web 提示 CORS**：正常构建不应把 CORS 原文展示给用户。若出现“线路暂时不可用”，先点击重试；仍失败时再检查 `www.cdngwc.net` 等直连线路，必要时配置 `JM_WEB_RELAY_URL` 并重新运行 `Deploy Web`。

**Worker 返回 403 target host is not allowed**：当前线路或图床不在允许列表。把确认过的域名后缀加入 Worker 配置，不要开放任意公网地址。

**视频播放失败**：MP4 通常不需要额外库；HLS 在 Web 端依赖页面中的 HLS.js CDN。若网络无法访问 jsDelivr，可把 `hls.js` 资产放到 `web/` 并改为本地脚本。
