<p align="center">
  <img src="assets/brand/jm_logo.png" width="112" height="112" alt="JMora Logo" />
</p>

<h1 align="center">JMora · 禁漫第三方客户端</h1>

<p align="center">
  <strong>JMora 2.0 统一原生体验：手机悬浮四入口，桌面图标侧栏与自适应双栏</strong><br />
  阅读优先 · 无站内广告 · 五端自适应 · 全局命令面板 · 线路自动测速 · APP 接口
</p>

<p align="center">
  <a href="https://github.com/DearLicy/JMora/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/DearLicy/JMora/actions/workflows/ci.yml/badge.svg" /></a>
  <a href="https://github.com/DearLicy/JMora/actions/workflows/pages.yml"><img alt="Deploy Web" src="https://github.com/DearLicy/JMora/actions/workflows/pages.yml/badge.svg" /></a>
  <a href="https://github.com/DearLicy/JMora/releases"><img alt="Release" src="https://img.shields.io/github/v/release/DearLicy/JMora?display_name=tag" /></a>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.35.1-02569B?logo=flutter" />
  <img alt="Android" src="https://img.shields.io/badge/Android-24%2B-3DDC84?logo=android&logoColor=white" />
  <img alt="iOS" src="https://img.shields.io/badge/iOS-unsigned%20IPA-000000?logo=apple&logoColor=white" />
  <img alt="Windows" src="https://img.shields.io/badge/Windows-10%2B-0078D4?logo=windows&logoColor=white" />
  <img alt="macOS" src="https://img.shields.io/badge/macOS-11%2B-000000?logo=apple&logoColor=white" />
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/License-GPL--3.0-blue" /></a>
</p>

<p align="center">
  <a href="https://dearlicy.github.io/JMora/"><strong>在线 Web 预览</strong></a>
  ·
  <a href="https://github.com/DearLicy/JMora/releases">Release 下载</a>
  ·
  <a href="docs/REPO_SETUP.md">仓库配置</a>
  ·
  <a href="docs/VALIDATION.md">验证记录</a>
</p>

---

## 关于

JMora 是一个面向禁漫 APP 接口的第三方 Flutter 客户端。它直接请求已确认的 APP JSON 接口，不渲染官方广告位，不依赖业务中转服务，并保留 APP 的线路/图源选择、账号会话、收藏、追漫、签到、周榜、专栏、讨论区、游戏库、小说、创作库、一番赏和通知能力。

> 仅用于个人学习、接口研究与已授权的测试账号验证。本项目不是禁漫官方客户端，不托管、不分发任何漫画内容。请遵守所在地区法律和站点服务条款。

## 功能

| 模块 | 能力 |
| --- | --- |
| 首页 | 品牌头部、组合快捷区、漫画/小说/专栏统一继续阅读、本机视频继续观看、精选主视觉、精选横滑与最近上新网格 |
| 搜索 | 标题、作者、JM 车号；热门标签、搜索历史、随机推荐；最新/浏览/喜欢/评分排序；今日/本周/本月/全部时间 |
| 分类 | 分类入口、子分类、标签、最近更新/人气切换 |
| 详情 | 手机全屏详情；Web/桌面双栏沉浸式详情；封面、作者、标签、作品/角色、统计、评论入口、官方下载信息、相关推荐、章节列表 |
| 周榜 | 周期分类、日漫/其他/韩漫筛选、排名网格、无限加载 |
| 专栏 | 官方专栏分页、完整 `/blog` 正文、段落/内嵌图片原生排版、全屏图文浏览、阅读进度恢复、浅色/护眼/深色与字号/行距设置、失败保留预览和响应式卡片 |
| 讨论区 | 站内话题流、剧透遮罩、楼中楼展开、主评论回复、本人评论删除与登录后评论发送 |
| 游戏库 | 官方游戏分类、热门入口、游戏卡片、外部官方链接；滚动分页、短列表加载更多、去重和失败重试 |
| 小说 | 小说列表、作者筛选、搜索、官方排序/时间筛选、详情、章节权限状态；发现/收藏切换、自定义收藏夹新建/重命名/删除、分页去重、失败重试、详情收藏、点赞、评论读取与发送 |
| 小说阅读器 | 独立沉浸阅读页、目录面板与锁定状态、章节和滚动比例续读、浅色/护眼/深色主题、字号/行距/段间距持久化、文本选择、桌面舒适行长、失败重试和章节边界处理 |
| 创作库 | 作者/创作分段、来源筛选、分页；作者主页、赞助入口、语言/来源筛选、作品正文、按页码排序的图片、相关作品和自写原生图集浏览器（自动隐藏、双击缩放、适配切换、相邻预热与失败重试） |
| 一番赏 | 官方活动列表、库存进度、详情、单抽/十连、序号结果与官方活动入口 |
| 影片 | 电影/视频/写真列表、详情、官方系列、相关推荐、原作漫画跳转；视频/写真使用当前标签类型请求详情，按影片 ID 保存续播位置；影片页提供本机继续观看历史，播放器全局恢复倍速和静音偏好，移动端支持横竖屏切换，播放完成可直接进入下一集并自动继续 |
| 阅读 | 纵向连续阅读、纵向双击沉浸缩放、单页翻页、双击 2.5x 与双指 1–4x 缩放、倍率反馈与自动复位、APP 切片还原、纵横模式精确页码同步、按布局边界定位当前页、上一话/下一话、章节末尾下一话预取、键盘导航、阅读进度恢复、贴边顶部栏、原生式底部控制面板、可滚动阅读设置和阅读偏好持久化 |
| 播放 | 自定义视频控制栏、缓冲进度、静音与倍速全局持久化、本机继续观看历史、移动端横竖屏切换、进度拖动、双击快退/快进 10 秒、结束重播、系列下一集直达与自动播放、Web 内置 HLS.js、HTTP 媒体自动升级 HTTPS、完整版入口与失败反馈 |
| 线路 | 加密线路清单、延迟测速、自动选择、手动切换、空结果线路回退 |
| 图源 | `app_shunts` 图源切换 |
| 账号 | 登录、JWT/AVS 会话持久化、退出登录 |
| 个人中心 | 全部收藏/自定义收藏夹/追漫，以及游客可用的漫画/小说/专栏统一最近阅读和最近观看列表；收藏和追漫支持滚动分页、去重和失败重试；签到、通知、任务和更多功能 |
| 主标签切换 | 懒加载 `PageView` 只布局当前页；画面与点击响应同步切换；页面状态和滚动位置继续保留 |
| 返回 | 主页面按标签访问历史返回；二级页面支持顶栏和系统返回 |
| 每日 | 签到、补签日历、JCoin/EXP 奖励状态 |
| 通知 | 站内通知列表、未读数入口 |
| 任务 | 官方称号/徽章/JCoin/EXP 四分区；称号切换、徽章购买确认、进度与完成状态同步 |
| 我的 | 用户等级/EXP/JCoin/收藏统计、统一最近阅读、签到、快捷入口、全部功能与账号操作 |
| 标签屏蔽 | 官方等级/冷却限制、逐标签开关、JSON 保存与失败恢复 |
| 设置 | 跟随系统/浅色/深色、内容语言、线路图源、无限滚动、阅读器模式、预加载、公告/更新/角标、缓存与数据、开源许可 |
| 主题 | JMora 2.0 暖灰/近黑设计系统、独立深色层级、无闪轻量入场与透明度按压反馈 |
| 桌面交互 | 侧栏“搜索与命令”入口、全局命令面板、创作库命令、四项主页面快捷键、搜索快捷键和快捷键帮助 |
| 构建 | Android / iOS / Web / Windows / macOS，GitHub Actions 全端发布 |
| 运营 | GitHub 远程公告、在线更新检查、本机已读/稍后状态 |

## 桌面快捷键

| 快捷键 | 操作 |
| --- | --- |
| `Ctrl / ⌘ + K` | 打开全局命令面板，搜索页面、创作库、通知、设置、公告或线路图源 |
| `Ctrl / ⌘ + 1–4` | 切换首页、分类、影片、我的 |
| `Ctrl / ⌘ + F` | 打开漫画搜索 |
| `?` | 打开快捷键帮助 |
| `↑ / ↓ / Enter / Esc` | 在命令面板中选择、执行或关闭 |

桌面侧栏同时提供可见的“搜索与命令”入口；命令面板在手机端使用底部弹层，在桌面端使用居中浮层，不需要记忆隐藏操作。

## 技术栈

| 层 | 技术 |
| --- | --- |
| UI | Flutter 3.35 / Material 3 |
| 状态 | Provider / ChangeNotifier |
| 网络 | Dio / 短时内存缓存 / 线路固定 |
| 存储 | SharedPreferences / 本地阅读进度 |
| 加密 | AES-256-ECB / MD5（PointyCastle + crypto） |
| 图片 | 原生解码切片重排 + Web 浏览器 `<img>` |
| 视频 | `video_player` / `video_player_win` + HLS.js Web 适配 |
| 预加载 | 封面暖缓存、详情悬停预取、阅读器相邻页预取 |
| CI/CD | GitHub Actions / Pages / Release |

## 架构

```mermaid
flowchart LR
    UI[Flutter Pages] --> C[JmAppController]
    C --> API[JmApi]
    API --> R[JmRouteManager]
    API --> CACHE[SharedPreferences]
    API --> NET[Official APP JSON API]
    CACHE --> LOCAL[Session / Reading Position / Theme]
    API --> IMG[JmScrambledImage]
    IMG --> CDN[Official Image CDN]
```

业务请求流程：

1. APP 加密线路清单 → 解出 `jm3_Server`。
2. 对线路执行 `/setting` 延迟测速，选择可用线路。
3. 请求携带 `Tokenparam`、`Token`；响应数据用时间戳派生密钥解密。
4. 图片地址返回后按 `scramble_id`、漫画 ID 和文件名计算切片数，在客户端重排。
5. 空画页的 HTTP 200 响应被视为线路异常，自动回退到其他线路。

## 接口来源

通过 REA 拆解 `JMComic3v2.1.14.apk` 的 Capacitor 前端与静态 JS chunk，并用 Craft Anything 的静态 JS 应用图确认 30 个路由与 83 个端点。客户端覆盖 `setting`、`latest`、`search`、`hot_tags`、`random_recommend`、`categories`、`week`、`blogs`、`forum`、`allgames`、`novels`、`search_novels`、`bonus`、`tasks`、`comment`、`album_download_2`、`videos` 等用户功能，并结合以下项目交叉验证：

- [ComicGUISpider](https://github.com/jasoneri/ComicGUISpider)
- [jmcomic-ai](https://github.com/hect0x7/jmcomic-ai)
- [JMComic-Crawler-Python](https://github.com/hect0x7/JMComic-Crawler-Python)
- [jm-view-server](https://github.com/hect0x7/jm-view-server)
- [JMComic-APK](https://github.com/hect0x7/JMComic-APK)
- [JMComic-qt](https://github.com/hect0x7/JMComic-qt)

详细接口、响应解密和切片算法见 [`docs/API_NOTES.md`](docs/API_NOTES.md)，功能覆盖与权限边界见 [`docs/FEATURE_MATRIX.md`](docs/FEATURE_MATRIX.md)。

## 快速开始

要求 Flutter `3.35.1` / Dart `3.9.x`。

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

构建：

```bash
flutter build web --release
flutter build apk --release
flutter build ios --release --no-codesign
flutter build windows --release
flutter build macos --release
```

正式包建议只在 GitHub Actions 构建，避免在低配置服务器上留下 Gradle、Xcode、CMake 和临时产物。`CI` 与 `Release` 会分别使用 Ubuntu、Windows、macOS runner。

代理测试（不要提交真实凭据）：

```bash
flutter run --dart-define=JM_PROXY=http://user:password@proxy.example:3128
```

Web 端使用浏览器直连模型：API 只发送必要的 `Token`/`Tokenparam` 头，封面、画页和视频封面使用浏览器原生 `<img>`，不会因为图床缺少 CORS 头而被 XHR 拦截。线路偶发 500/Cloudflare 挑战时会自动重试并固定首个可用线路；只有所有直连线路都不可用时，才需要部署仓库内置的 Cloudflare Worker 作为可选回退，步骤见 [`docs/WEB_CORS_RELAY.md`](docs/WEB_CORS_RELAY.md)。`JM_PROXY` 只对原生 Dart HttpClient 生效。

## GitHub Actions

仓库已包含：

- [`ci.yml`](.github/workflows/ci.yml)：PR 运行格式检查、analyze、test、Android 和 Web；`main` 或手动运行还会构建 Windows、macOS 与 unsigned iOS 预览包。
- [`pages.yml`](.github/workflows/pages.yml)：`main` 自动部署 Flutter Web 到 GitHub Pages。
- [`release.yml`](.github/workflows/release.yml)：推送 `v*` tag 或手动触发，构建 Android APK、Web zip、Windows zip、macOS zip、可选 unsigned iOS IPA，并自动创建 Release；每个产物都带 SHA-256。
- [`dependency-review.yml`](.github/workflows/dependency-review.yml)：PR 依赖安全审查。
- [`deploy-relay.yml`](.github/workflows/deploy-relay.yml)：可选部署 Cloudflare Web CORS 中继。
- [Dependabot](.github/dependabot.yml)、Issue 模板、PR 模板、CODEOWNERS、SECURITY、CONTRIBUTING 和 Code of Conduct。

依赖更新按 GitHub Actions、Gradle 和 pub 分组；项目固定 Flutter `3.35.1` 作为可复现基线，Dependabot 会忽略当前 Dart SDK 无法解析的版本。GitHub Pages、Dependency Graph、分支保护和正式签名配置步骤见 [`docs/REPO_SETUP.md`](docs/REPO_SETUP.md)。Web 跨域中继见 [`docs/WEB_CORS_RELAY.md`](docs/WEB_CORS_RELAY.md)。

## 产物

从 [最新 Release](https://github.com/DearLicy/JMora/releases) 下载：

- Android APK
- Web 静态站 zip
- Windows x64 zip
- macOS unsigned app zip
- 可选 unsigned iOS IPA
- `SHA256SUMS.txt` 和构建信息文件

本地构建产物位于 `dist/`，不会提交到 Git。正式发布请使用 GitHub Release 工作流；未配置 keystore 时 Android release 会回退到 debug signing，并在 Release 日志和 `BUILD_INFO-android.txt` 中标注，不能作为商店发布包。服务器只执行格式检查、静态分析和测试，不承担五端正式打包。

## 安全与隐私

- 不提交密码、JWT、`AVS` cookie、代理凭据或账号私有数据。
- 登录 token 存于本机 SharedPreferences，不承诺硬件级密钥保护；公共设备不建议登录。
- 测试账号的签到、补签、收藏、点赞等写入操作应由用户主动触发，CI 不执行真实写操作。
- 安全问题请走仓库 Security 私有报告流程，不要公开粘贴凭证。

## 已知边界

- APP 域名、线路、图床和活动字段会变化；客户端有内置兜底线路和手动切换，但不保证官方接口永久兼容。
- 评论读取、剧透遮罩、楼中楼展开、回复嵌套、登录后评论发送、本人评论删除、任务称号切换、徽章购买、一番赏抽取和标签屏蔽编辑已接入；评论投票、官方下载实际文件仍依赖官方登录态、验证码或付费权限，客户端不会绕过这些限制。
- 周榜、专栏、讨论区、游戏库、小说和一番赏接口会在不同线路返回 500/401；客户端使用线路回退并对未登录状态显示明确提示。
- Web 端已处理 API 预检、图床图片和线路重试；若官方线路整体返回 500/Cloudflare 挑战，可使用可选 Worker 中继。
- iOS 构建需要 macOS/Xcode，仓库的 Actions 生成 unsigned IPA，不包含开发者签名。
- macOS 构建由 GitHub Actions 生成 unsigned `.app.zip`，首次打开需要在系统设置中确认来源；Windows 产物为免安装 zip，尚未生成 MSIX 安装器。
- 不提供绕过账号权限、付费内容或地区限制的能力。

## 目录

```text
lib/
├── main.dart
└── jm/
    ├── api/       # API、线路、AES、图片切片网络层
    ├── auth/      # 会话、主题、阅读位置与偏好
    ├── layout/    # 手机 / 桌面断点与响应式网格
    ├── models/    # 接口实体
    ├── pages/     # 首页、搜索、分类、详情、阅读器、周榜、专栏、讨论区、游戏、小说、番赏、任务、设置、我的
    ├── services/  # 公告、更新、预加载与 Web 中继
    ├── theme/     # JMora 2.0 设计令牌与主题
    ├── utils/     # 格式化、代理配置
    └── widgets/   # 封面、卡片、功能横条、切图阅读器等共享组件
```

## 验证与许可

- [`docs/VALIDATION.md`](docs/VALIDATION.md)：格式检查、测试、Web/Android 构建和运行时 smoke 记录。
- 本项目基于 [Dramora](https://github.com/DearLicy/Dramora) 的 GPL-3.0 代码与视觉约定重构，采用 GPL-3.0 发布。
- 禁漫名称、图标、接口与内容权利归原权利人所有；JMora 与禁漫官方无隶属关系。
