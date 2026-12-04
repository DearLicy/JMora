# Changelog

All notable changes to JMora are documented here.

## [0.5.0] - 2026-12-05

### Added

- JM 周榜、专栏、讨论区、游戏库、小说、一番赏和任务页面，接入 APK 静态分析确认的真实 APP 端点。
- 热门标签、搜索历史、随机推荐、收藏夹筛选、阅读历史和章节切换。
- 评论读取、剧透遮罩、登录后评论发送入口，以及官方下载信息入口。
- 完整设置页：跟随系统/浅色/深色、内容语言、线路图源、无限滚动、阅读器模式、预加载数量、公告/更新/角标、缓存与数据、开源许可。
- 手机端原生式个人中心：账号等级、EXP、JCoin、收藏统计、最近阅读、签到和快捷入口。

### Changed

- 手机底部导航选中态改为完整胶囊，背景覆盖图标和文字，并加入可打断的淡入与缩放切换。
- 一级导航收缩为首页、分类、影片、我的四项；搜索移到首页顶部，收藏/追漫/最近阅读直接在个人中心网格展示。
- Web/桌面漫画详情改为小红书式双栏沉浸式布局，首页瀑布流卡片加入标题、作者和更新时间信息。
- 漫画阅读器使用自定义悬浮顶部/底部控制栏、章节切换、持久化阅读偏好和按设置预取画页。
- 版本提升到 `0.5.0+6`，正式构建仍只由 GitHub Actions 执行。

### Documented

- 新增 `docs/FEATURE_MATRIX.md`，逐项记录已实现、受官方权限限制和明确不伪造的能力。
- 扩充 `docs/API_NOTES.md`，记录 Craft Anything 静态 JS 应用图、路由、端点和线路差异。

## [0.4.0] - 2026-12-05

### Added

- Windows and macOS platform targets, including desktop icons, window sizing, sandbox network access, and Windows `video_player` support.
- Adaptive navigation: a Dramora-style native bottom bar on phones and a Blogstream/Xiaohongshu-style side rail on web and desktop.
- Desktop discovery feed with horizontal editorial picks and a responsive masonry comic grid.
- Cover, detail, and adjacent manga-page prefetching; album and chapter responses use short-lived memory caches.

### Changed

- Comic, search, category, library, movie, and related grids now adapt from two columns on phones to multi-column desktop layouts.
- Page transitions, press feedback, hover states, and scroll physics are tuned for each form factor.
- Release packaging now targets Web, Android, Windows, macOS, and iOS from GitHub Actions.

## [0.3.0] - 2026-12-04

### Changed

- CI now builds a release-mode Android APK on every pull request and `main` push.
- Dependabot updates are grouped by ecosystem and guarded against dependency versions that require a newer Dart SDK than the pinned Flutter baseline.
- Dependency Graph is enabled for repository dependency review; release artifacts include build metadata and aggregate checksums.
- The Web build can use a Cloudflare CORS relay configured by `JM_WEB_RELAY_URL`.

### Fixed

- Web covers and manga pages now use a browser-native `<img>` surface, so image CDNs no longer need CORS headers.
- Web route probing validates and decrypts the `setting` payload before selecting a line, retries quickly, and pins the first working host.
- Browser requests no longer expose raw Dio/CORS errors to the user; route failures are shown as a concise retry message.
- Release workflow now reads the documented `ANDROID_STORE_PASSWORD` secret and fails clearly when only part of the signing configuration is present.

### Added

- Remote GitHub announcement feed with local cache, unread state, today snooze and acknowledgement.
- In-app update check against GitHub Releases with release notes and platform download links.
- Movie/video discovery, detail pages and a custom video player surface with web HLS support.
- Immersive manga reader with vertical/paged modes, progress, fit-width/fit-height, zoom and reader settings.

## [0.2.0] - 2026-12-04

### Added

- Search sorting by latest, views, likes and score; time filters for today, week, month and all time.
- Long-press removal from the favorites shelf.
- Local reading position restore and remote watch-history recording.
- In-app notification center with unread count.
- Android release signing through `android/key.properties` and GitHub Secrets.
- GitHub Actions CI, Pages deployment, tagged releases, dependency review and Dependabot.
- Issue templates, PR template, CODEOWNERS, security and contributor policies.
- Model and crypto tests.

### Changed

- Detail-page favorite button now toggles add/remove using the server response type.
- Version metadata is centralized in `JmAppMetadata` and bumped to `0.2.0+2`.
- README now documents architecture, build/release flow, repository setup and security boundaries.

### Fixed

- Reader fallback now treats an empty APP image list as a failed route instead of a successful empty chapter.
- Route probing uses the selected setting timestamp for response decryption.
- CI test execution avoids proxy environment interfering with the local Flutter test websocket.

## [0.1.0] - 2026-12-04

### Added

- Initial Flutter Android/iOS/Web client.
- APP route manifest decryption and automatic route probing.
- Login, browsing, search, categories, detail, reader, favorites, watch history and daily check-in UI.
- AES response decryption and JM image slice reconstruction.
