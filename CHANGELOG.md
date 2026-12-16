# Changelog

All notable changes to JMora are documented here.

## [Unreleased]

- 命令面板支持多词搜索、一键清除和显式关闭。
- 键盘导航始终滚动到选中项；移动端搜索不会被软键盘遮挡。
- 尊重系统减少动态效果，保留输入法组合输入。

## [0.8.26] - 2026-12-06

### Added

- 首页新增“继续观看”横向轨道，展示本机最近视频历史。
- 首页视频卡片支持自动续播、进度/剩余时长和单条移除。

### Changed

- 移动端“继续观看”位于快捷入口与精选推荐之间，桌面端位于快捷入口与编辑精选之间。
- 首页刷新会同步重读视频历史；影片页、个人中心和首页共享 `JmVideoHistoryStore`。
- 继续阅读与继续观看保持独立轨道，避免阅读和视频内容互相混淆。

### Fixed

- 修复首页只能恢复漫画/小说/专栏、无法快速恢复最近视频的问题。
- 修复桌面首页缺少视频历史入口的问题。
- 修复首页移除观看记录后轨道不能立即消失的问题。

### Verified

- 新增移动端首页继续观看、桌面端继续观看与移除测试。
- 相关测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，103 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 215 项全部通过。

## [0.8.25] - 2026-12-06

### Added

- 个人中心“我的内容”新增“最近观看”段，游客可以使用本机视频历史。
- 最近观看复用视频历史卡片，支持自动续播、进度/剩余时长和单条移除。

### Changed

- 视频历史卡片抽成 `JmVideoHistoryCard`，影片页和个人中心共用同一组件。
- “我的内容”改为四段紧凑标签，适配 320px 与放大字体布局。
- 个人中心刷新时同步重新读取视频观看历史。

### Fixed

- 修复视频观看历史只能在影片页查看、个人中心无法恢复的问题。
- 修复游客在个人中心看不到本机观看记录的问题。
- 修复四段内容标签在紧凑屏上需要额外横向空间的问题。

### Verified

- 新增游客个人中心“最近观看”、紧凑大字体、移除和空状态测试。
- 相关测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，103 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 213 项全部通过。

## [0.8.24] - 2026-12-06

### Added

- 新增 `JmVideoHistoryStore`，保存视频观看标题、封面、类型、播放位置、总时长和更新时间。
- 视频页新增“继续观看”横向历史卡片，可直接打开对应详情并自动续播。
- 历史卡片支持单条移除，最多保留 30 条，按最近观看时间倒序。

### Changed

- 视频播放器在保存续播进度的同时更新本机观看历史。
- 影片列表加载结构改为 CustomScrollView，继续观看记录位于列表上方。
- 影片列表加载失败时，本机继续观看记录仍保留展示并可恢复。

### Fixed

- 修复影片缺少本机观看历史、无法从首页或影片页快速继续观看的问题。
- 修复影片列表离线时本机观看历史被整体隐藏的问题。
- 修复接近结尾、片头或极短进度会被留在“继续观看”列表的问题。

### Verified

- `test/jm_video_history_store_test.dart` 3 项、播放器历史写入 1 项和影片页历史/离线测试 2 项全部通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，102 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 212 项全部通过。

## [0.8.23] - 2026-12-06

### Added

- 视频播放结束时新增“下一集”原生按钮，显示后续系列标题。
- 播放器通过 `JmVideoPlayerDecision.nextEpisode` 将下一集选择回传影片详情。
- 下一集详情支持自动播放标记，替换当前详情后继续打开播放器。

### Changed

- 影片详情根据 `videoSeries` 当前条目查找下一集，并只向播放器暴露真实后续标题。
- 下一集播放走详情替换而不是叠加新播放器路由，返回路径仍保持简洁。
- 当前条目、全量地址均为空时，播放按钮会明确提示“当前影片没有可播放地址”。

### Fixed

- 修复系列视频播放完成后只能重播、无法直接进入下一集的问题。
- 修复系列连续播放需要多次返回和重新查找详情的问题。
- 修复没有可播放地址时点击播放按钮静默无响应的问题。

### Verified

- `test/jm_video_player_test.dart` 14 项、偏好存储 3 项与系列详情串联 1 项全部通过。
- 视频播放器 14 项与系列详情测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，100 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 206 项全部通过。

## [0.8.22] - 2026-12-06

### Added

- 视频播放器新增全局倍速与静音偏好，下次打开任意影片时自动应用上次选择。
- Android、iOS 播放器新增横竖屏切换按钮，Web 与桌面端自动隐藏该操作。
- 新增 `JmVideoPreferencesStore`，对不支持的历史倍速值自动归一为 `1x`。

### Changed

- 播放器初始化时先恢复倍速和静音，再恢复续播进度并自动播放。
- 退出播放器时仅移动端重置系统方向设置，避免影响桌面和 Web 布局。
- 视频播放器和影片详情的外部完整版打开统一增加无效地址、打开失败和异常反馈。

### Fixed

- 修复更换影片后倍速和静音状态丢失的问题。
- 修复手机播放器只能依赖物理旋转、没有可见横竖屏切换入口的问题。
- 修复完整版链接打开失败时没有任何提示的问题。

### Verified

- `test/jm_video_player_test.dart` 13 项与 `test/jm_video_preferences_store_test.dart` 3 项全部通过。
- 视频播放器与偏好存储 16 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，100 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 204 项全部通过。

## [0.8.21] - 2026-12-06

### Added

- 纵向漫画阅读支持双击画页进入独立沉浸查看层，在黑色画布上继续双击或双指缩放当前画页。
- 沉浸查看层显示当前页、总页数和 `1–4x` 实时倍率，并提供原生关闭按钮。
- `Esc`、Android 系统返回和 iOS 返回手势会优先关闭沉浸查看层，再次返回才退出阅读器。

### Changed

- 沉浸查看层复用当前章节的切片还原、图片构建与前后页预加载能力，不会加载另一套错误画页。
- 进入查看层时暂停主阅读器控制层自动隐藏，退出后恢复控制栏并启动新的自动隐藏计时。
- 横向双击缩放、纵向沉浸缩放共用 `JmZoomableImage`，双击定位、捏合、动画和缩放边界保持一致。

### Fixed

- 修复默认纵向阅读没有画页缩放入口的问题。
- 修复沉浸缩放打开后系统返回可能直接退出整个阅读器的问题。
- 修复关闭沉浸查看后主阅读器控制栏没有恢复的问题。

### Verified

- `test/jm_reader_test.dart` 扩展为 16 项，覆盖横向双击与双指缩放、纵向沉浸查看、倍率显示、关闭按钮、`Esc`、系统返回、章节预取和多端布局。
- 同一组 16 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，98 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 198 项全部通过。

## [0.8.20] - 2026-12-06

### Added

- 横向漫画阅读支持双击画面在点击位置放大到 2.5 倍，再次双击恢复原始比例。
- 支持双指 1–4 倍连续缩放，并在底部原生控制栏显示当前缩放倍率。
- 临近章节末尾时自动预取下一话接口与最多 6 张画页，同一章节只预取一次。
- 新增可注入的阅读器图片预加载回调，测试可以完整验证下一话预取而不会发起真实图床请求。

### Changed

- 阅读器手势改为独立缩放表面：单击左右区域翻页、单击中间切换控制栏，双击与双指缩放互不阻塞。
- 翻页、横向/纵向切换、画页适配切换和章节替换都会复位缩放，避免新画页继承旧变换。
- 单击翻页宽度改为读取页面实际布局约束，不再依赖 MediaQuery 的全局宽度。
- 下一话预取遵循“预加载画页”开关；失败后不会阻塞当前章节，后续再次接近章节末尾可重新尝试。

### Fixed

- 修复漫画横向阅读只有捏合缩放、缺少原生双击缩放和倍率反馈的问题。
- 修复添加缩放识别后单指点击可能不再翻页的问题。
- 修复缩放状态在翻页或切换阅读模式后可能残留的问题。
- 修复到达章节末尾后下一话仍需从零加载的问题。

### Verified

- `test/jm_reader_test.dart` 扩展为 14 项，覆盖双击缩放、双指缩放、倍率显示、缩放复位、单击翻页、模式同步、章节边界、下一话预取、键盘导航、320×568、844×390、1440×900 和 1.6 倍字体。
- 同一组 14 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，98 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 196 项全部通过。

## [0.8.19] - 2026-12-06

### Added

- 漫画阅读器新增顶部“上一话 / 下一话”直达操作，章节目录统一按官方 `sort` 排序，并在首尾章节禁用无效按钮。
- 桌面端新增方向键、`PageUp` / `PageDown` 翻页，空格显示或隐藏控制层，`Esc` 返回。
- 新增 `JmReaderImageBuilder` 与可控预加载开关，便于完整 Widget 回归而不发起真实图片请求。

### Changed

- 纵向连续阅读改用 `ScrollablePositionedList`，通过真实绘制边界定位当前画页，不再按 `maxScrollExtent` 比例猜测页码。
- 阅读方式和画页适配统一走同一套状态更新逻辑；底部工具栏与设置面板都会持久化偏好。
- 纵向与横向模式切换会在新列表挂载后的下一帧恢复当前页，避免 PageView 尚未挂载时跳页失效。
- 纵向末页会识别真实滚动终点，短页不会把页码错误停在倒数第二页。

### Fixed

- 修复横向转纵向后不定位到当前画页、纵向转横向时页码丢失和模式设置两处行为不一致的问题。
- 修复不等高画页使用整体滚动比例估算导致跳页、保存错误页码的问题。
- 修复底部工具栏切换画页适配只更新当前页面、不会持久化到下次启动的问题。
- 修复恢复越界页码时横向 PageView 可能在挂载前使用非法索引的问题。

### Verified

- 新增 `test/jm_reader_test.dart` 共 10 项测试，覆盖首次加载、失败重试、横向/纵向越界页钳制、双向模式同步、偏好持久化、真实布局页定位、章节边界、键盘导航、320×568、844×390、1440×900 和 1.6 倍字体。
- 同一组 10 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，97 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 192 项全部通过。

## [0.8.18] - 2026-12-06

### Added

- 最近阅读升级为漫画、小说和专栏统一历史，首页“继续阅读”、个人中心最近阅读和最近阅读页共享同一份本机数据。
- `JmReadingPosition` 新增内容类型与进度比例，保留旧版漫画 JSON 兼容；旧历史自动迁移为漫画记录。
- 新增共享 `openJmReadingHistoryEntry` 恢复入口：漫画直接打开阅读器，小说加载详情后定位章节，专栏打开完整图文详情。
- 新增 `JmReadingHistoryTile`，显示类型徽章、封面、标题、章节/百分比、进度条、相对时间和单条移除按钮。
- 小说与专栏阅读器在加载、切后台和退出时写入统一历史，并同步当前章节与滚动比例。

### Fixed

- 修复小说和专栏虽然能单独续读，却不会出现在首页继续阅读、个人中心或最近阅读页的问题。
- 修复游客在个人中心看不到本机最近阅读记录的问题。
- 修复清空最近阅读只删除漫画历史、未同步清除小说/专栏进度的问题。
- 修复同名 ID 的漫画、小说或专栏可能被历史去重和删除操作互相覆盖的问题，记录现在按“类型 + ID”区分。
- 修复 320px 和 1.6 倍字体下历史卡片类型与时间行溢出的问题。

### Verified

- 新增 `test/jm_reading_history_test.dart` 共 12 项测试，覆盖旧数据迁移、三种内容去重与持久化、模块进度清理、小说/专栏写入与滚动进度、历史恢复、游客个人中心、最近阅读页和多端布局。
- 统一阅读历史 12 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- 临时 Widget 截图检查 390×844 手机与 1440×900 桌面历史列表，检查后删除临时测试和截图。
- `dart format --output=none --set-exit-if-changed lib test` 通过，96 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 182 项全部通过。

## [0.8.17] - 2026-12-06

### Added

- 专栏详情改用 `getBlog(id)` 请求完整 `/blog?id=` 内容，优先展示列表中的可读预览，再替换为完整正文。
- 新增 `JmArticleContentParser`，按原顺序解析文本段落与 `<img>` 内嵌图片，支持 `data-src`、`data-original`、协议相对 URL 和相对图床路径。
- 新增 `JmBlogDetailPage` 原生长文阅读器，支持浅色、护眼、深色主题，字号、行距持久化，滚动比例续读和下拉刷新。
- 内嵌图片支持点击进入现有沉浸式图集浏览器；封面与正文图片共用原图查看能力。
- 新增 `JmArticleReaderStore`，按专栏 ID 保存滚动进度，在滚动、切后台、返回和销毁时写入。
- 专栏列表新增分页去重、失败暂停、手动重试和响应式卡片；320px 大字体下自动从左右布局改为上下堆叠。

### Fixed

- 修复专栏详情从未请求 `/blog`，导致只能看到列表摘要的问题。
- 修复正文内嵌图片被纯文本转换完全丢弃的问题。
- 修复完整内容请求失败时详情页没有重试入口、空白或丢失预览正文的问题。
- 修复长文没有阅读进度、字体设置和桌面舒适行宽的问题。
- 过滤专栏 HTML 中的脚本、样式、注释、`data:` 占位图和 `javascript:` 等不安全图片地址。

### Verified

- 新增 `test/jm_blog_reader_test.dart` 共 17 项测试，覆盖图文解析、安全过滤、完整内容拉取、失败保留预览、图集跳转、空态、设置持久化、续读、返回保存、分页重试、320×568、844×390、1440×900 和 1.6 倍字体。
- 新增 1 项 `/blogs` 与 `/blog` 请求参数契约测试。
- 专栏 17 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- 临时 Widget 截图检查 390×844 手机与 1440×900 桌面长文布局，检查后删除临时测试和截图。
- `dart format --output=none --set-exit-if-changed lib test` 通过，93 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 170 项全部通过。

## [0.8.16] - 2026-12-06

### Added

- 小说阅读器拆分为独立 `JmNovelReaderPage`，顶部与底部控制层可点击正文显示/隐藏，4 秒后自动隐藏，隐藏时保留干净的沉浸阅读画面。
- 新增小说目录底部面板，显示当前章节、NEW、需登录和需购买状态；长目录可滚动，并会按当前章节位置打开。
- 新增 `JmNovelReaderStore`，按小说 ID 保存章节 ID、章节序号和滚动比例；详情页优先显示“继续阅读”，并在切后台、滚动、切章和退出时保存进度。
- 新增浅色、护眼、深色三套阅读主题，以及字号、行距、段间距设置；修改即时预览并持久化。
- 新增正文单换行/段落解析、长段落句读拆分、桌面 860px 阅读区约束、章节末尾前后章操作和阅读百分比。

### Fixed

- 修复小说退出后无法从上次章节和滚动位置继续阅读的问题。
- 修复小说目录只能靠上一章/下一章切换、无法直接查看长目录和锁定章节的问题。
- 修复点击正文时 `SelectionArea` 抢占手势、控制层无法稳定显示/隐藏的问题；改用原始指针位移与持续时间判定，同时保留文本选择。
- 修复切换章节时旧滚动位置被带入新章节、滚动进度保存可能互相覆盖的问题。
- 修复桌面端正文横跨整个窗口导致行长过长，以及小屏、横屏和 1.6 倍字体下控制层拥挤的问题。

### Verified

- 新增 `test/jm_novel_reader_test.dart` 共 17 项测试，覆盖加载成功、失败重试、空章节、目录锁定、首尾边界、设置持久化、章节/滚动恢复、滚动保存、沉浸控制、返回保存、240 章长目录、320×568、844×390、1440×900 和 1.6 倍字体。
- 小说阅读器 17 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- 临时 Widget 截图检查 390×844 手机与 1440×900 桌面布局，确认桌面正文居中限宽；检查后删除临时测试与截图。
- `dart format --output=none --set-exit-if-changed lib test` 通过，89 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 152 项全部通过。

## [0.8.15] - 2026-12-06

### Added

- 影片详情新增官方视频系列区，选择系列条目时替换当前详情页，避免重复观看堆积路由。
- 新增 `JmVideoProgressStore`，按影片 ID 保存续播位置；暂停、拖动、退出、切后台和每 5 秒自动保存。
- 恢复播放时显示“已从 mm:ss 继续播放”，片头 5 秒内或距离结尾 8 秒内自动清理无效进度。

### Fixed

- 修复已解析的 `videoSeries` 从未展示、用户无法进入同一影片系列其他条目的问题。
- 修复退出视频后无法从上次位置继续观看的问题。
- 修复接近片尾退出后下次可能直接落在结束状态的问题。

### Verified

- 新增 2 项视频续播 Widget 回归、3 项进度存储单元测试和 1 项影片系列跳转回归。
- 视频播放器与进度存储共 13 项测试在 VM 和 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 135 项全部通过。

## [0.8.14] - 2026-12-06

### Added

- 新增可复用 `JmImageGalleryPage`，创作库图片改为原生沉浸式图集浏览。
- 图集支持 4 秒自动隐藏控制层、单击恢复、双击 2.5x 缩放、屏幕/填充切换、页码与缩放倍数。
- 新增相邻图片预热、图片加载失败重试、手机底部悬浮页码和桌面左右翻页按钮。

### Fixed

- 修复图集整屏点击手势覆盖控制层，导致返回、适配与桌面翻页按钮点击被抢占的问题。
- 修复图集没有自动隐藏、没有双击缩放、切图不预热和加载失败无法重试的问题。
- 修复空图集缺少明确返回入口以及放大字体下顶部控制拥挤的问题。

### Verified

- 新增 8 项图集 Widget 回归，覆盖自动隐藏/恢复、滑动翻页、适配切换、双击缩放、桌面箭头、返回、空图集、320×568 手机和 1.6 倍字体。
- 同一组 8 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- 临时 Widget 截图检查 390×844 手机与 1440×900 桌面图集布局，检查后删除临时截图。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 129 项全部通过。

## [0.8.13] - 2026-12-06

### Added

- 视频播放器新增已缓冲区间、静音状态、播放结束重播、双击画面左右区域快退/快进 10 秒和“快进/快退 10 秒”原生反馈。
- 新增视频播放器大小屏自适应控制栏：手机紧凑排列，横屏与桌面限制内容最大宽度 1200px。
- 新增视频播放器完整 Widget 回归，覆盖播放、暂停、缓冲、结束重播、静音、倍速、进度拖动、错误重试和多端布局。

### Fixed

- 修复视频播放中隐藏控制层后中央仍残留暂停按钮的问题；中央按钮现在只在暂停或结束时显示。
- 修复整屏手势层包裹所有控制栏、导致播放、静音和进度条点击与父级手势竞争的问题；画面手势层已移到控制层下方。
- 修复 Web 自动播放静音后音量图标仍显示有声的问题，以及手动静音在暂停和恢复播放后丢失的问题。
- 修复视频进度条只显示已播放区间、无法判断缓冲范围的问题。

### Verified

- 新增 8 项视频播放器 Widget 测试，覆盖正常播放、暂停/重播、双击跳转、静音保持、倍速选择、时间轴拖动、缓冲态、初始化失败重试、320×568、844×390、1440×900 和 1.6 倍字体。
- 临时 Widget 截图检查 390×844 播放态与 1440×900 暂停态，检查后删除临时截图。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 121 项全部通过。

## [0.8.12] - 2026-12-06

### Added

- 新增官方标签屏蔽设置页，入口位于个人中心常用服务和桌面命令面板。
- 按官方 `tag_block` 读取 `editable/unlocked/level/level_ok/tag_list/saved_tags` 等状态。
- 支持逐标签开关、未修改拦截、等级 8 锁定、冷却时间提示和保存中状态。
- 使用官方 JSON POST `{tags:[...]}` 保存屏蔽列表，成功后重新读取服务端状态。

### Fixed

- 保存失败、未登录、等级不足或冷却期内不伪造成功状态，保留当前选择并显示明确提示。
- 标签屏蔽请求不自动重试，避免写操作重复提交。
- 修复阅读器顶部控制层被 `StackFit.expand` 拉伸到整屏、返回键和标题实际垂直居中在屏幕中部的问题；顶部栏现在贴边并按内容自适应高度。
- 重构阅读器底部控制层：移除低对比描边胶囊和覆盖画页的大面积灰色渐变，改为深色圆角面板、独立页码/百分比层级、全宽进度条和三个至少 48dp 的原生式触控动作。
- 阅读器底部控制层在手机上贴底铺满，在桌面端自动收为 780px 居中悬浮条；横屏和窄屏使用紧凑布局，不压缩触控区域。

### Verified

- APK 静态分析确认 GET `/tag_block?action=form` 与 JSON POST `/tag_block` 的字段契约。
- 模型回归覆盖 `tag_list`、`saved_tags`、等级/可编辑/冷却字段。
- Widget 回归覆盖标签开关、保存成功、等级锁定和保存失败保留选择。
- Widget 回归验证阅读器顶部栏贴边、底部面板无渐变、手机/横屏/桌面宽度无溢出，并检查三个阅读动作的触控高度。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 113 项全部通过。

## [0.8.11] - 2026-12-05

### Added

- 一番赏详情新增单抽和十连按钮，使用官方 `GET /bonus_draw?id=&times=`。
- 抽取前显示活动名、抽取次数和 JCoin 消耗确认，余额或库存不足时不发起请求。
- 抽取成功后展示官方返回的序号，支持复制全部序号，并刷新活动库存与账号 JCoin。
- 抽取失败、未登录或活动结束时保留当前页面和重试入口。

### Fixed

- 抽取请求固定只发送一次且不进行线路重试，避免响应丢失时重复扣币或重复抽取。
- 已修正关联番赏切换后“前往官方活动页”仍使用旧活动链接的问题。
- 空图片地址不再创建无意义的网络图片请求。

### Verified

- APK 静态分析确认 `bonus_draw` 使用 GET 查询参数 `{id,times}`，次数为 1 或 10；结果包含 `serials[].code/coin/sold/remain`。
- 模型回归覆盖序号对象、字符串序号、余额、库存和抽取记录字段。
- Widget 回归覆盖单抽确认、序号结果、余额展示和失败后按钮恢复。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 108 项全部通过。

## [0.8.10] - 2026-12-05

### Added

- 任务中心新增官方四个分区：称号、徽章、JCoin、EXP，并按 `type`/`filter` 请求 `/tasks`。
- 称号页显示已解锁/未解锁状态，支持把已解锁称号设为当前称号；成功后同步更新本机账号资料。
- 徽章页支持“我的/全部”筛选、徽章图片、JCoin 价格和购买确认；购买成功后刷新我的徽章。
- JCoin/EXP 页展示官方 `rule_data` 进度、目标和奖励数值。

### Fixed

- 纠正旧版把 `/coin` 当作通用任务奖励领取接口的误读；官方 APK 中 `/coin` 用于徽章购买。
- 旧版任务卡片不再把称号内容当作任务描述，也不会再显示错误的“领取奖励”按钮。
- 任务接口 `errorMsg` 现在会作为失败提示返回，失败时保留当前页面和可重试状态。
- Web 端单个线路出现连接错误或 CORS 失败时继续尝试其余安全线路，避免较大的徽章/任务响应卡在首选线路。

### Verified

- APK 静态分析确认：`/tasks` GET 接收 `type/filter`；`/tasks` POST 接收 `{type,uid,task_id}` 用于称号切换；`/coin` POST 接收 `{uid,task_id}` 用于徽章购买。
- 模型回归覆盖称号、徽章、JCoin、EXP 的 `name/content/coin/rule_data/done` 字段和进度归一化。
- Widget 回归覆盖称号切换确认、徽章购买成功/失败、四个分区切换和 JCoin/EXP 只读边界。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 104 项全部通过。

## [0.8.9] - 2026-12-05

### Fixed

- 主标签容器从 `IndexedStack` 改为禁用滑动的懒加载 `PageView`，只让当前页面参与布局、绘制和命中测试，切换后不再残留“我的”旧画面。
- 四个主页面继续使用 `AutomaticKeepAliveClientMixin` 保留滚动位置、分页游标和已加载数据；影片页也补齐状态保活。
- Web 封面改用 `WebHtmlElementStrategy.prefer`，由 Flutter 引擎统一管理无 CORS 的 HTML `<img>` 平台视图，移除每个封面独立注册 `HtmlElementView` 的旧实现。
- Web 端禁用封面 `Hero` 飞行动画，避免从详情页返回或在主标签间切换时，HTML 图片层停留在新页面之上。
- 主标签快速连续切换、系统返回和桌面数字快捷键继续只落到最终选中页面。

### Verified

- Widget 回归覆盖切换首帧旧页面不可点击、新页面立即可命中、快速连续切换、四个主标签快捷键和“我的”滚动位置恢复。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 全部通过。

## [0.8.8] - 2026-12-05

### Added

- 可领取任务卡片新增“领取奖励”，提交官方 `/coin` 接口的 `uid` 与 `task_id`。
- 领取前显示奖励内容确认弹窗，提交期间按钮显示进度并禁用重复操作。
- 领取成功后刷新任务列表和完成状态；失败、登录失效或网络异常时保留原卡片。
- 任务模型兼容官方 `done` 完成字段，避免已领取任务继续显示可领取。

### Fixed

- 任务领取失败不改变 `claimed` 状态，不伪造 JCoin/EXP 奖励。
- 任务卡片使用稳定 ID 标识，刷新后领取按钮和进度状态不会串到其他任务。
- 未登录、目标未完成或已领取任务不显示领取入口。

### Verified

- 新增 `/coin` 请求字段测试：`uid`、`task_id`。
- Widget 回归覆盖可领取任务确认、成功刷新、失败保留可领取状态和稳定卡片标识。
- `dart format --output=none --set-exit-if-changed lib test` 通过，80 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 100 项全部通过。

## [0.8.7] - 2026-12-05

### Added

- 评论与楼中楼模型解析 `UID`，只在当前登录用户的本人内容上显示删除入口。
- 主评论和回复均支持删除，删除前使用高强调确认弹窗，避免误触。
- 接入官方 `/comment_delete`，提交 `comment_id` 与漫画 `aid` 或小说 `nid` 上下文。
- 删除成功后刷新评论第一页；服务端拒绝、登录失效或网络失败时保留原评论并显示错误。

### Fixed

- 删除自己的主评论和回复分别使用对应 `CID`，不会误删父评论或相邻回复。
- 删除请求失败不清空评论列表、不伪造本地删除成功状态。
- 回复展开状态和删除确认状态互不干扰，删除后仍保持评论分页逻辑。

### Verified

- 新增 `UID` 解析、本人评论可见性、主评论删除、楼中楼回复删除、`comment_delete` 字段和刷新测试。
- 删除接口字段断言覆盖 `comment_id`、`aid`、`bid`、`nid`。
- `dart format --output=none --set-exit-if-changed lib test` 通过，80 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 97 项全部通过。

## [0.8.6] - 2026-12-05

### Added

- 评论模型接入官方 `replys` 楼中楼字段，解析回复作者、头像、时间、等级和正文。
- 评论卡片新增“查看 N 条回复 / 收起回复”，支持逐条展开楼中楼内容。
- 每条主评论新增“回复”操作，输入框显示回复目标，并支持取消回复。
- 定向回复复用官方 `comment` POST 请求的 `comment_id` 字段，漫画和小说评论共用同一套交互。

### Fixed

- 回复发送成功后清空回复目标和输入内容，再刷新第一页评论，避免目标残留到下一次评论。
- 回复列表按官方顺序独立展示，不改变主评论分页、去重和失败重试逻辑。
- 回复展开状态只影响当前评论卡片，不触发整页重载。

### Verified

- 新增 `replys` 嵌套模型解析测试，覆盖回复 ID、作者、头像、等级和纯文本内容。
- Widget 回归覆盖回复展开/收起、回复目标提示、取消入口、`comment_id` 发送和发送后清空。
- `dart format --output=none --set-exit-if-changed lib test` 通过，80 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 94 项全部通过。

## [0.8.5] - 2026-12-05

### Added

- 漫画收藏夹支持新建、重命名和删除，入口固定在个人中心收藏夹横向条右侧。
- 收藏夹为空时仍显示“全部收藏”和管理入口，可直接创建第一个收藏夹。
- 已收藏漫画详情页新增“移动到收藏夹”，通过官方移动操作归档漫画。
- 新增共享漫画收藏夹管理面板和选择面板，统一空状态、删除确认、名称校验和错误提示。

### Fixed

- 收藏夹变更成功后刷新收藏夹列表和当前收藏页；删除当前筛选夹后回到全部收藏。
- 收藏夹操作失败不会关闭面板或伪造本地成功状态。
- 没有自定义收藏夹时，详情页移动操作会提示先创建，不发送无效的移动请求。

### Verified

- 新增 `/favorite_folder` 表单字段测试：`type/folder_id/folder_name/aid`。
- Widget 回归覆盖新建、重命名、删除、空列表管理入口、详情页移动和收藏夹失败恢复。
- `dart format --output=none --set-exit-if-changed lib test` 通过，80 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 92 项全部通过。

## [0.8.4] - 2026-12-05

### Added

- 接入 APP 官方创作库五个只读接口：作者列表、创作列表、作者主页、作品信息和作品详情。
- 新增创作库页面：作者/创作分段、来源筛选、分页加载、空状态、初始错误重试和加载更多失败重试。
- 新增作者主页：头像与背景、语言/来源筛选、赞助平台入口和公开作品网格。
- 新增作品详情：正文、按页码排序的图片、相关作品和自写沉浸式图片浏览器；浏览器支持缩放、横向翻页和左右导航。
- 我的页“发现更多”和桌面命令面板新增创作库入口，不增加第五个底部导航。

### Fixed

- 创作分页失败后暂停自动加载，只允许用户点击重试，避免滚到底部反复请求同一失败页。
- 快速切换创作来源时失效旧请求，迟到的旧来源结果不会覆盖当前列表。
- 相关作品接口失败不影响作品正文和图片浏览。

### Verified

- 新增创作库模型、嵌套响应解包、绝对/相对图片地址、过滤器、分页失败暂停与重试、来源切换、空状态、相关作品可选失败、作品详情和沉浸浏览测试。
- Widget 回归覆盖 320px、390px、1440px，作者主页和作品详情在手机/桌面宽度均无布局异常。
- `dart format --output=none --set-exit-if-changed lib test` 通过，79 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 89 项全部通过。

## [0.8.3] - 2026-12-05

### Fixed

- 主页面容器从手工 `Stack + Offstage` 切换改为框架原生 `IndexedStack`，由渲染层只绘制当前选中的主标签。
- 彻底移除主标签页的 `SlideTransition` 和页面级 `RepaintBoundary` 合成层，避免低端 Web/移动设备在切换后继续显示“我的”旧画面而点击已落到新页面。
- 主标签切换时画面、语义、命中测试和底部导航选中态在首帧同步更新；快速连续切换只保留最终页面。

### Changed

- 隐藏页面仍保持挂载并暂停内部动画，返回时保留已加载数据、分页状态和滚动位置。
- 320px、390px 手机布局与 1440px 桌面侧栏继续使用同一套页面状态和返回历史。

### Verified

- Widget 回归覆盖切换首帧旧页不可见、快速连续切换、个人中心滚动位置跨标签保持和四项主页面快捷键。
- `dart format --output=none --set-exit-if-changed lib test` 通过，75 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 70 项全部通过。

## [0.8.2] - 2026-12-05

### Added

- 小说发现页新增官方排序与时间筛选：最新、全部、今日、本周、本月、最多浏览、最多章节和最多爱心。
- 筛选条支持横向滚动，并在 320px 紧凑手机上保持完整可操作。
- 时间筛选没有内容时显示“当前筛选没有小说”，引导用户切换“全部”或“最新”。

### Fixed

- 修复通用请求把时间戳写入 `t`、覆盖小说和漫画时间筛选参数的问题；请求时间戳改用独立 `_` 参数。
- 切换小说筛选会失效旧请求、清空旧列表、重置页码并回到顶部，避免不同排序结果串页。
- 搜索模式下隐藏排序条，清空搜索后恢复当前筛选状态。

### Verified

- 新增小说筛选参数、320px 筛选条、空筛选状态和底层请求参数测试。
- 官方接口只读探测确认 `mr/mv/mp` 返回不同首条小说；本周/本月当前返回空集合。
- `dart format --output=none --set-exit-if-changed lib test` 通过，75 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 70 项全部通过。

## [0.8.1] - 2026-12-05

### Added

- 小说收藏页新增“管理”入口，可新建、重命名和删除自定义收藏夹。
- 收藏夹名称输入支持空值校验；删除前显示不可撤销确认，写入期间禁用重复操作。
- 写操作成功后重新读取 `folder_list`，同步更新收藏夹筛选、数量和当前小说列表。
- 删除当前正在筛选的收藏夹后，会自动回退到“全部收藏”。

### Fixed

- 收藏夹写接口失败时保留管理面板和现有列表，不再关闭面板或显示本地假成功。
- 收藏夹列表刷新失败时会明确提示“操作已提交但列表刷新失败”，避免误判为写操作失败。
- 管理按钮和文件夹行在手机与桌面宽度下使用同一套响应式面板。

### Verified

- 新增收藏夹新建、重命名、删除、空名称校验、写失败、管理面板保持和桌面布局测试。
- `dart format --output=none --set-exit-if-changed lib test` 通过，74 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 68 项全部通过。

## [0.8.0] - 2026-12-05

### Added

- 小说详情新增“点赞/取消点赞”按钮，点赞数即时更新，初始状态来自官方 `liked/likes` 字段。
- 小说详情新增“评论”入口，复用统一评论面板读取和发送小说评论。
- 评论面板支持分页加载、按评论 ID 去重、加载更多、失败暂停、手动重试和到底状态。
- 登录用户发送评论成功后自动清空输入并刷新第一页；游客发送前先打开登录面板，登录成功后继续发送。

### Changed

- 评论面板的分页与错误恢复由漫画/小说详情共用，漫画评论也同步获得相同稳定性。
- 小说详情新增评论数量解析 `comment_total`，评论入口直接显示官方数量。
- 小说互动按钮在 320px 紧凑手机上使用两行等宽布局，避免挤压标题、简介和章节列表。

### Verified

- 新增小说点赞、取消点赞、评论分页去重、加载更多失败重试、登录后发送和游客登录提示测试。
- `dart format --output=none --set-exit-if-changed lib test` 通过，74 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 65 项全部通过。

## [0.7.9] - 2026-12-05

### Added

- 小说页新增“发现 / 小说收藏”分段入口，发现列表与收藏列表各自保留页码、滚动和加载状态。
- 小说收藏支持自定义收藏夹横向筛选、分页加载、按小说 ID 去重、空收藏夹和到底状态。
- 小说详情新增收藏/取消收藏按钮；未登录时会先打开登录面板，返回收藏列表后自动刷新。
- 小说详情解析官方 `is_favorite`、`liked` 字段；收藏状态与官方账号保持同步。
- 小说发现和收藏列表都补齐“加载更多 / 加载失败，点此重试 / 已经到底了”三态页脚。

### Fixed

- 小说发现分页失败后不再静默无响应；失败会暂停自动加载，只允许用户点击重试。
- 切换小说收藏夹或搜索词时会失效旧请求，避免旧数据覆盖新列表。
- 小说卡片增加稳定测试标识，修复折叠/滚动后难以自动验证交互的问题。

### Verified

- 新增小说收藏模型、游客提示、收藏夹切换、分页去重、失败重试、空状态、初始错误恢复、桌面布局和详情收藏/取消收藏测试。
- `dart format --output=none --set-exit-if-changed lib test` 通过，74 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 62 项全部通过。

## [0.7.8] - 2026-12-05

### Fixed

- 主标签切换不再让旧页与新页同时参与绘制；从“我的”切到首页、分类或影片时，旧页会在首帧立即退出绘制、语义和命中测试。
- 修复低帧率设备、Web 平台视图或浏览器合成抖动下，屏幕仍显示“我的”但点击已落到新页面的卡 UI 错位。
- 页面状态继续常驻，切换回来仍保留已加载数据和滚动位置，不会因为修复视觉问题而重新加载。

### Changed

- 移除旧页 220ms 交叉淡出，改为新页面 190ms 轻量位移入场；切换反馈更短、更稳定，也不会产生两层页面重叠。
- 主页面包装层统一使用 `Offstage + TickerMode + RepaintBoundary`，隐藏页不再消耗内部动画帧。

### Verified

- 新增切换首帧旧页不可见、快速连续切换只显示最终页面、个人中心滚动位置跨标签保留测试。
- `dart format --output=none --set-exit-if-changed lib test` 通过，74 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 53 项全部通过。

## [0.7.7] - 2026-12-05

### Added

- 游戏库支持滚动分页，并在第一页不足一屏时提供“加载更多”按钮回退。
- 分类切换会重置页码并回到顶部，游戏条目不重复追加。
- 新增“正在加载更多 / 加载失败，点此重试 / 已经到底了”分页状态。

### Fixed

- 游戏分页失败后暂停自动加载，避免列表停在底部时反复请求同一页。
- 游戏分类切换会失效旧请求，避免旧分类结果覆盖新分类列表。

### Verified

- 新增游戏分页、分类重置、重复项、失败重试和到底状态测试。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 51 项全部通过。

## [0.7.6] - 2026-12-05

### Added

- 个人中心收藏和追漫新增滚动分页，接近底部时自动加载下一页。
- 下一页按漫画 ID 去重后追加，避免官方接口重复条目。
- 新增“正在加载更多”“加载失败，点此重试”“已经到底了”分页状态。
- 收藏、追漫和收藏夹分别维护页码与到底状态，切换时不会串页。

### Fixed

- 修复分页失败且页面停在底部时，滚动监听自动重复请求同一页的问题；失败后暂停自动加载，只有用户点击才重试。
- 账号切换时同步清理分页页码、到底状态和加载更多错误。

### Verified

- 新增收藏分页去重、追漫独立分页、加载失败重试和切页隔离测试。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 49 项全部通过。

## [0.7.5] - 2026-12-05

### Added

- 个人中心“收藏”新增横向收藏夹筛选：全部收藏 + 自定义收藏夹。
- 收藏夹按钮显示名称和数量，切换后重新加载对应收藏列表。
- 收藏夹列表接口失败时不影响默认收藏；单文件夹读取失败时显示可重试错误状态。

### Changed

- 刷新个人中心时先同步收藏夹清单，再加载当前收藏，避免已删除文件夹产生错位数据。
- 退出或切换账号时自动清空收藏夹选择和文件夹缓存。

### Verified

- 新增收藏夹切换、接口失败降级、单文件夹读取失败、手机与桌面布局测试。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 46 项全部通过。

## [0.7.4] - 2026-12-05

### Fixed

- 修复从“我的”切换到其他主页面时，旧页面视觉冻结在屏幕上但新页面已经接管点击响应的 Tab 卡 UI 问题。
- `TickerMode` 不再包住 Tab 的 `AnimatedOpacity` / `AnimatedSlide` 过渡层；失焦页面只暂停内部动画，切换动画本身继续正常运行。

### Added

- 新增页面切换渲染回归测试，直接验证旧页面透明度会从 `1` 随动画下降，并在结束后稳定为 `0`。

### Verified

- `dart format --output=none --set-exit-if-changed lib test` 通过，74 个文件无改动。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 43 项全部通过。

## [0.7.3] - 2026-12-05

### Fixed

- 修复 `/videos` 在视频、写真标签中仍返回 `video_type=movie`，导致详情按错误类型请求或无法播放的问题；当前标签类型现在是详情请求的权威来源。
- 修复影片详情使用 `http://` 媒体地址时，在 GitHub Pages 等 HTTPS 页面被浏览器当作 mixed content 拦截的问题；播放器会自动把 HTTP 媒体地址升级为 HTTPS。
- 修复 Web 视频错误态仍显示底部播放器控件、重试时复用已失败控制器以及 HLS 组件缺失时没有明确错误的问题。
- 修复漫画阅读器顶部/底部控制层的 `Center` 占满整屏高度，导致返回和设置按钮看起来正常但点击区域落在屏幕中央的问题。
- 修复主页面返回始终跳首页的问题；现在会按标签访问历史返回分类、影片或首页。

### Changed

- HLS.js 1.6.15 light 构建改为仓库内静态资源，不再依赖 jsDelivr CDN；许可证同步加入第三方声明。
- 阅读器统一使用深色沉浸式主题，顶部改为渐变控制层，底部改为页数、进度和三项工具组成的紧凑控制条。
- 阅读设置改为可滚动深色面板，小屏和横屏下不再因固定高度内容溢出。
- 空状态和视频错误态复用统一的可滚动错误布局。

### Added

- 新增影片视频/写真标签到详情请求类型的回归测试。
- 新增 HTTP 媒体地址 HTTPS 升级测试。
- 新增标签历史返回和阅读器深色控制层 Widget 测试。

### Verified

- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 全部通过。
- 真实只读接口探测确认视频、写真条目可能返回错误 `video_type`，且 HTTP m3u8 地址可通过 HTTPS 正常访问并返回 CORS 允许头。

## [0.7.2] - 2026-12-05

### Added

- 桌面侧栏新增可见的“搜索与命令”入口，不再只能依赖隐藏快捷键。
- 新增全局命令面板，可按页面或服务名称搜索，并用方向键、Enter、Esc 操作；手机使用底部弹层，桌面使用居中浮层。
- 命令面板可直接进入首页、分类、影片、我的、搜索、站内通知、设置、公告中心、线路与图源以及快捷键帮助。
- 新增 `Ctrl/⌘ + K` 命令面板、`Ctrl/⌘ + 1–4` 主页面切换、`Ctrl/⌘ + F` 搜索和 `?` 快捷键帮助。
- 新增命令搜索执行、四项页面快捷键、快捷键帮助和长错误状态 Widget 回归测试。

### Changed

- 桌面侧栏导航加入选中语义；页面包装器增加稳定的 Tab 测试标识。
- 空状态在有限高度视口中改为可滚动布局，无界高度容器仍保持原有居中行为。

### Fixed

- 修复弱网或线路全部失败时，超长错误文本在影片页等固定高度区域中产生纵向溢出 688px 的问题。
- 修复命令面板搜索框无法稳定接收 Enter/Esc 等操作键的问题。

### Verified

- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 通过。
- `flutter test --no-pub` 全部通过。
- 正式 Android、Web、Windows、macOS 与 unsigned iOS 产物由 GitHub Actions 构建。

## [0.7.1] - 2026-12-04

### Added

- 详情页右上角“更多”现在提供复制漫画链接、浏览器打开、官方下载信息和评论入口。
- 番赏详情中的相关活动卡片可以直接切换当前活动并重新读取详情。
- 登录态个人中心 Widget 回归测试，覆盖用户名、UID、等级/JCoin、签到状态、未读指标和服务入口。
- 详情页更多菜单 Widget 回归测试。

### Changed

- `JmAppController` 创建时立即恢复缓存用户和本地阅读历史，不再等到网络启动阶段完成。
- 设置、通知、线路、详情评论、影片详情、每日签到、阅读器和视频播放器统一使用 `JmPressable` 的透明度按压与语义标签。
- 页面层已移除旧 `InkWell` 交互，保留原生手势仅用于阅读器翻页和视频点击层。

### Verified

- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 通过。
- 登录态个人中心 390×844 实图检查通过。
- 相关 Widget 测试全部通过。

## [0.7.0] - 2026-12-04

### Changed

- 全局重构为 JMora 2.0 设计系统：近黑/近白主操作、暖灰纸面、独立深色 surface、22–28px 面板和统一 CJK 字体继承。
- “我的”改为账号区、我的内容、常用服务与发现三层结构；桌面端变为 360px 账号/服务栏与自适应内容库双栏。
- 首页新增品牌头部、组合快捷面板、继续阅读横滑、精选推荐和最近上新网格。
- 分类页改为分类网格 + 标签面板；分类详情使用双段排序胶囊。
- 影片页改为页面头、电影/视频/写真分段、搜索框和媒体网格。
- 搜索页改为关键词/最新分段、两组筛选胶囊、随机推荐、搜索历史和热门标签面板。
- 手机底栏改为悬浮四入口胶囊；桌面侧栏同步重做，Tab 使用 220ms 交叉淡入和轻微位移。
- 设置页和通知页统一页面头、分组面板和新的深色层级。

### Added

- 新增 `lib/jm/widgets/jm_ui.dart` 共享设计系统：PageHeader、SectionHeading、Panel、SegmentedControl、ListRow、Metric、IconAction 和 RoundIconButton。
- 新增分类、影片、搜索和首页 Mock API Widget smoke，覆盖手机布局与交互。
- 新增 RootShell 指定初始 Tab 和可关闭启动检查的测试入口。
- 新增 `docs/UI_REDESIGN_V2.md` 设计决策与页面说明。

### Fixed

- 修复悬浮底栏使用未收缩 `Center` 占满整屏高度，导致页面主体实际高度为 0 的问题。
- 修复滚动容器中的 `JmContentFrame` 在无界高度下不参与正常布局的问题。
- 修复 FilledButton、OutlinedButton 和 TextButton 未显式继承 CJK fallback，导致按钮中文可能显示方框的问题。
- 补充 Web viewport meta，修复手机浏览器按桌面宽度缩放导致公告弹层和页面右侧被裁切的问题。

### Verified

- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 通过。
- 组件截图完成 390×844 与 1440×900 的浅色、深色视觉检查。

## [0.6.0] - 2026-12-04

### Changed

- 重写 `JmPressable`：对齐 Dramora 的透明度叠色反馈，移除缩放、弹簧和水波纹，补充语义标签、禁用状态和悬停预取。
- 主题令牌对齐 Dramora：18px 卡片圆角、12px 输入框/按钮圆角、中性浅灰填充、FadeForwards 页面转场、统一下拉刷新和低干扰阴影。
- 手机底栏改为 Dramora 原始 60px 结构，选中胶囊完整覆盖图标与文字；一级入口继续严格保持首页、分类、影片、我的四项。
- 首页主视觉从 410px 收敛为 Dramora 式 228/250px，加入 TickerMode 感知、循环轮播、拖动暂停和三入口快捷卡。
- 首页从重复的七宫格功能带和最多五段推荐区，收敛为“主视觉 + 三入口 + 精选横滑 + 最近上新网格”。
- 分类页改为中性原生分组列表；影片页改为大号三 Tab、搜索框和双列卡片，不再使用独立网页式 AppBar。
- “我的”页对齐 Dramora 无标题头部、固定宽度统计、简洁账号信息、访客登录按钮和个人作品网格。
- 漫画卡片减少作者/更新时间堆叠，统一 16px 圆角、底部遮罩和两行标题信息密度。

### Added

- 新增四项底栏、首页搜索/消息入口、三入口快捷区和手机宽度 Widget 测试。
- CI 新增加载 unsigned iOS IPA 的预览 job；`workflow_dispatch` 会在 Actions 上同时验证 Android、Web、Windows、macOS 与 iOS。

### Verified

- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 通过，无 warning 或 error。
- `flutter test --no-pub` 26 项全部通过。
- 390×844 组件截图的首页、访客个人中心和四项底栏完成临时视觉检查，截图只写入 `/tmp` 后删除。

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
