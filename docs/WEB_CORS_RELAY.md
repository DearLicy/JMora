# Web CORS 中继

JMora Web 版会请求官方 APP API。APP API 要求 `Token`、`Tokenparam`、`X-Requested-With` 等自定义请求头，浏览器会先发送 CORS preflight；官方接口未把 GitHub Pages 加入允许来源，因此直接从 Pages 请求会显示跨域错误。

原生 Android/iOS 不需要中继；Web 版需要一个小的 relay。仓库内置 Cloudflare Worker 和本地 Wrangler 配置。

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

5. 重新运行 **Deploy Web**。工作流会把变量注入 `--dart-define=JM_WEB_RELAY`，Flutter Web 会通过 Worker 请求 API、manifest、封面和画页。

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
- 公开部署时建议把 `wrangler.toml` 的 `ALLOWED_ORIGIN` 固定为 Pages 域名，不要使用 `*`。

## 常见问题

**页面提示“Web 预览需要配置 CORS 中继”**：`JM_WEB_RELAY_URL` 未注入，或 Pages 使用的是旧构建。检查变量后重新运行 `Deploy Web`。

**Worker 返回 403 target host is not allowed**：当前线路或图床不在允许列表。把确认过的域名后缀加入 Worker 配置，不要开放任意公网地址。

**视频播放失败**：MP4 通常不需要额外库；HLS 在 Web 端依赖页面中的 HLS.js CDN。若网络无法访问 jsDelivr，可把 `hls.js` 资产放到 `web/` 并改为本地脚本。
