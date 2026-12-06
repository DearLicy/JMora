# 验证记录

## 静态检查

```text
flutter analyze        -> No issues found
flutter test           -> 8 tests passed
flutter build web      -> build/web -> dist/JMora-0.2.0-web.zip
flutter build apk      -> build/app/outputs/flutter-apk/app-release.apk -> dist/JMora-0.2.0-android.apk
```

## APK

```text
package: com.dearlicy.jmora
versionName: 0.2.0
versionCode: 2
minSdkVersion: 24
targetSdkVersion: 36
application-label: JMora
SHA-256: 79fc3cdbae171dba3534c3d21bdf1bb58c9e4fa8d8e922bbbe9ca4fd394bf709
Web zip SHA-256: 98f54bfda075060873ac9782d66eee9310abcb91c5bb3088e506f789a3a62500
```

REA `inspect_apk_signature` 观察到 v2 签名块存在、签名内容自洽；构建配置目前使用 Flutter 模板的 debug signing config，所以这是可安装测试包，不是生产签名包。REA 不验证证书链、签名真实性或发布身份。

## Web 运行时

用本地 Chromium + Playwright 给 Flutter Web 页面拦截并转发官方 APP 接口，完成以下 smoke：

1. 线路清单获取、AES 解密、线路测速和自动选择。
2. `/setting` 成功，图源域名可加载。
3. 首页 `/promote`、`/latest` 和封面图片成功渲染。
4. 点击漫画卡片进入 `/album` 详情。
5. 点击继续阅读进入 `/comic_read`，纵向画页与切片还原可见。
6. 注入已验证的测试会话后，`/favorite` 与 `/daily` 成功返回；个人页展示 JCoin、收藏数、等级和签到状态。
7. 签到弹层展示 12 月日历、已签到日期、补签 2/5 和今日签到按钮。
8. 0.2.0 构建重新验证首页、搜索筛选页、详情和阅读器 smoke。

测试中没有调用签到/补签按钮，没有消耗账号的补签次数，也没有执行收藏添加、点赞、退出登录等写操作。

## 网页端与 APP 端差异

- `18comic.vip` 在当前测试网络返回 Cloudflare challenge，未依赖网页 DOM 作为首版实现依据。
- APP 的 `/comic_read` 在相同测试条件下出现线路差异：一部分线路返回 200 + 空 `images`，另一部分线路返回完整画页。客户端必须把空图片列表当成线路失败并回退。
- 网页端更多依赖 HTML 解析；本项目实现走 APP 的加密 JSON 接口，更适合 Flutter 原生/Web 直接复用。

## 限制

- 当前服务器没有连接 Android 设备或模拟器，Android 端只完成编译、manifest 和 APK 签名结构检查；相同 Dart UI/接口逻辑在 Web 上完成动态验证。
- 没有执行 iOS 构建（Linux 环境不提供 Xcode）。
- 没有对账号执行会改变状态的签到、补签、收藏、点赞等写操作。

## 0.2.0 新增验证

- 搜索页展示最新/浏览/喜欢/评分排序和今日/本周/本月时间筛选。
- 阅读器打开时写入本机阅读位置，并向 `/watch_list` 记录阅读历史。
- 详情页收藏按钮根据服务端 `type=add/edit/move/remove` 切换状态；书架支持长按移除收藏。
- 站内通知页与未读数入口已接入。
- GitHub Actions 工作流通过 `actionlint 1.7.7` 校验。

## GitHub 远端验证

2026-12-04 已确认：

- `CI` 运行 `47347287055` 在 `main` 上成功，`Analyze & Test` 和 `Web build` 均通过。
- `Deploy Web` 运行 `47347287107` 成功，Pages artifact 已上传。
- `https://dearlicy.github.io/JMora/` 返回 HTTP 200，`flutter_bootstrap.js` 和 `main.dart.js` 可访问。
- 仓库 Dependency Graph 已启用，依赖比较接口可正常返回 PR 差异。
- Dependabot 对 `shared_preferences`、`cupertino_icons` 和 `url_launcher` 的新版本请求已确认需要 Dart 3.11/3.12，因此项目保留 Flutter 3.35.1 兼容基线并在 Dependabot 中屏蔽这些版本。
- Release 工作流的 Android 签名 Secret 名称已统一为 `ANDROID_STORE_PASSWORD`；未配置 keystore 时会明确标记为 debug signing。

## 0.3.0 远程配置与新媒体验证

```text
flutter analyze        -> No issues found
flutter test           -> 13 tests passed
flutter build web      -> build/web
flutter build apk      -> build/app/outputs/flutter-apk/app-release.apk
```

本地构建：

```text
APK SHA-256: c0aaf6ea8bacac794ee57136f0461a7a336bf71ee9fd150a1fd94e4a8330ac6e
Web zip SHA-256: c27eb5e61f117fbb4f05a578171efebf890e8fc58fe01f3c79cca92f89cd8c7f
APK size: 58,096,726 bytes
```

- Cloudflare Worker 已用 `wrangler dev --local` 启动验证：OPTIONS 返回 204，CORS 允许自定义 Token 头，未知目标返回 403。
- Web 默认使用 `www.cdngwc.net` 等返回 CORS 头的线路；浏览器已验证只带 `Token`/`Tokenparam` 的 `/setting` 请求可返回 200。Cloudflare Worker 仅作为线路不支持 CORS 时的可选回退。
- 干净 Chromium profile 的直连 smoke 中，首轮线路优先 `www.cdngwc.net`；成功样本记录为 `0` 个 CORS 失败、`0` 个图片 CORS 失败、`0` 个 API 请求失败。
- 首页封面、详情页封面和漫画阅读页画页均使用浏览器原生 `<img>`；阅读页实际加载 `tencent.jmdanjonproxy.xyz` 的 WebP 画页时未出现图片 CORS 失败。
- 线路全部失败时会自动进行 3 轮重试；最终失败界面只显示“线路暂时不可用，请稍后重试”，不再把 DioException/CORS 原文暴露给用户。
- 远程公告 JSON、公告模型、更新版本比较和影片详情解析已由单元测试覆盖。
- 新增的影片播放器和 HLS.js Web 适配通过 Web/Android 编译；当前测试网络未取得可播放的影片 CDN 流，因此没有声称完成真实视频播放 smoke。

## Release 工作流验证

`Release` 手动运行 `47360227591` 已完成：

- tag 校验、Android APK、Web zip、unsigned iOS IPA 和 GitHub Release 发布全部通过。
- 预览 release：`v0.3.0-rc.1`，已标记为 prerelease。
- Android `BUILD_INFO-android.txt` 明确记录 `signing=debug-fallback`；正式商店包仍需配置 keystore secrets。
- `SHA256SUMS.txt` 和三类 `BUILD_INFO-*.txt` 已上传到 Release。

GitHub 的 `releases/latest` 默认不返回 prerelease，因此在线更新要真正提示用户升级，需要在配置 Android signing secrets 后发布正式 `v0.3.0`。

## 0.4.0 五端与自适应 UI

本版本按照“构建全部交给 GitHub Actions”的要求，本机只执行静态检查和单元测试，不生成 Android/iOS/Windows/macOS 安装包。

```text
flutter analyze        -> No issues found
flutter test           -> 13 tests passed
```

计划由 Actions 验证：

- Ubuntu：Flutter Web、Android APK、隐私/格式/测试。
- Windows：`flutter build windows --release` 并生成免安装 zip。
- macOS：`flutter build macos --release` 并生成 unsigned `.app.zip`。
- macOS：unsigned iOS IPA。
- Web/桌面：侧栏、瀑布流、悬停预取和宽屏网格。
- 手机：Dramora 式底栏、缩放按压反馈和 Bouncing 滚动物理。
- 阅读器：打开后预热当前页前后 2 页；封面与详情卡片悬停会预取对应数据。

GitHub Actions 运行 `47381052772` 已全部通过：

- `Analyze & Test`：format、analyze、13 项测试与 coverage 上传通过。
- `Web build`：artifact 14,360,461 bytes。
- `Android build`：debug-signed fallback APK artifact 28,897,154 bytes。
- `Windows build`：Windows x64 免安装 zip artifact 15,748,306 bytes。
- `macOS build`：unsigned `.app.zip` artifact 23,504,472 bytes。
- Windows job 固定使用 `windows-2022` runner，避免 Flutter 3.35 在 `windows-latest` 上误选 Visual Studio 2019。

正式 SHA-256、签名状态和 unsigned iOS IPA 由后续 `Release` workflow 生成并记录。

## 0.5.0 功能补全与自适应 UI

本版本继续遵守“正式打包只交给 GitHub Actions”。本机没有生成 release 安装包，只执行格式化、静态分析、单元/Widget 测试和 debug Web smoke。

```text
dart format --output=none --set-exit-if-changed lib test -> 0 changed
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 23 tests passed
```

Debug Web smoke 使用本地 `flutter run -d web-server` 和独立 Chromium：

- 390×844 手机视口：首页功能横条、编辑精选、小说/漫画瀑布流和底部导航正常渲染；选中导航胶囊完整覆盖图标与文字。
- 390×844 手机视口：底部导航只保留首页/分类/影片/我的四项；首页搜索改为顶部独立搜索栏，个人中心直接展示收藏/追漫/最近阅读网格。
- 390×844 手机视口：远程公告弹层可关闭，关闭后首页和“我的”页可正常滚动。
- 390×844 手机视口：设置页分组、开关、滑动条和底部安全区正常；Widget smoke 未发现 overflow。
- 1440×900 桌面视口：左侧栏、顶部搜索、功能横条、横向编辑精选和多列瀑布流正常渲染。
- 1440×900 桌面视口：漫画详情为双栏沉浸式弹层，左侧封面/媒体，右侧标题、统计、操作、评论入口、章节和相关推荐。
- APK 静态路由与端点由 REA/Craft Anything 读取；公开 API 只在客户端运行时探测，测试没有提交 Cookie、JWT、代理凭据或账号私有数据。
- 本机 smoke 结束后关闭了 flutter web-server 和 Chromium，没有在仓库生成 release 产物。

正式 Android/Web/Windows/macOS/iOS 产物仍需由 GitHub Actions 重新构建并记录 Release SHA-256。

## 0.6.0 Dramora 细节还原

本版本只在本机执行 Flutter 格式、静态分析、Widget/单元测试和临时组件截图，不生成任何正式安装包。

```text
dart format --output=none --set-exit-if-changed lib test -> 通过
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 26 tests passed
```

视觉与交互核对：

- 按压组件不再缩放，统一使用 Dramora 的透明度叠色，并保留桌面悬停预取和语义标签。
- 主题对齐 Dramora：卡片 18px、输入框/按钮 12px、中性浅灰填充、低干扰阴影和 FadeForwards 转场。
- 手机底栏为 60px，四项固定为首页、分类、影片、我的；选中胶囊完整包住图标和文字。
- 首页主视觉在手机上为 228px，支持 TickerMode 暂停、拖动暂停和循环轮播；七宫格功能带收敛为三入口快捷卡。
- 首页只保留一段“精选推荐”横滑和“最近上新”网格，减少重复分区和网页式信息密度。
- 分类、影片、我的页面完成中性原生布局与信息层级调整；临时 390×844 截图检查后已从 `/tmp` 删除。
- 新增 Widget 测试覆盖四项导航、首页搜索/消息入口和三入口快捷区手机宽度布局。

五端正式验证交由 GitHub Actions；CI 新增 unsigned iOS 预览 job，手动 `workflow_dispatch` 会同时运行 Android、Web、Windows、macOS 和 iOS。

## 0.7.0 前端整体重构

本版本按照“整个前端重新设计”的要求，统一重建应用壳、主题、首页、分类、影片、搜索、设置、通知和个人中心，不在本机生成正式安装包。

```text
dart format --output=none --set-exit-if-changed lib test -> 通过
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 全部通过
```

视觉门禁：

- 390×844 浅色：账号卡、内容库、常用服务和悬浮底栏正常，无横向溢出。
- 390×844 深色：使用独立深色 surface，主按钮为近白，正文和辅助信息对比正常。
- 1440×900 浅色：224px 图标侧栏、360px 账号/服务栏、右侧内容库双栏正常。
- 1440×900 深色：侧栏、双栏内容与底部服务层级正常。
- 修复悬浮底栏占满屏幕高度导致页面主体为 0 高的问题，并增加 RootShell 回归测试。

页面结构：

- “我的”：账号区 → 我的内容 → 常用服务 → 发现更多。
- 首页：品牌头部 → 搜索 → 主视觉 → 组合快捷区 → 继续阅读 → 精选推荐 → 最近上新。
- 分类：页面头 → 搜索 → 分类网格 → 热门标签；详情分类使用双段排序胶囊。
- 影片：页面头 → 三类型分段 → 搜索 → 媒体网格。
- 搜索：关键词/最新分段 → 排序与时间筛选 → 随机推荐、最近搜索与热门标签。

临时截图只写入 `/tmp`，检查完成后删除；正式 Web/Android/iOS/Windows/macOS 结果由 GitHub Actions 重新生成。

## 0.7.1 交互补全与稳定性

```text
dart format --output=none --set-exit-if-changed lib test -> 通过
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 全部通过
```

- 登录态个人中心在 390×844 实图检查通过：用户名、PLUS、UID、等级/JCoin、今日已签、收藏/最近阅读/未读指标和未读角标均正常。
- 详情页“更多”菜单可打开并显示复制链接、浏览器打开、官方下载和评论入口。
- 番赏相关活动卡片可切换活动详情，不再存在空回调。
- 页面层旧 `InkWell` 已替换为统一按压组件；阅读器翻页和视频点击层保留必要原生手势。
- 缓存用户和本地阅读历史在控制器创建阶段恢复，登录态页面不再等待网络启动完成。
- 临时截图检查后已删除，工作区保持干净。

## 0.7.2 桌面命令面板与弱网稳定性

本版本继续遵守“服务器只做检查，正式打包全部交给 GitHub Actions”的约束，没有在本机生成 APK、IPA、Web zip 或桌面安装包。

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，73 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 37 tests passed
```

桌面交互验证：

- 1440×900 真实 `MediaQuery` 桌面视口下，224px 侧栏显示“搜索与命令”入口和 `Ctrl K` 提示。
- `Ctrl + K` 打开命令面板；输入“设置”后列表只保留设置命令，Enter 可进入设置页。
- `Ctrl + 1–4` 依次切换首页、分类、影片、我的；四项页面使用稳定测试标识验证选中状态。
- `?` 打开桌面快捷键帮助；命令面板和帮助浮层均支持 Esc 关闭。
- 命令面板使用可搜索页面/服务列表，覆盖搜索、通知、设置、公告中心、线路图源和快捷键帮助。

弱网与布局修复：

- 在桌面影片页复现线路失败场景时，原始长错误文本曾造成 688px 纵向溢出。
- `JmEmptyState` 现在在有限高度视口中使用滚动容器，在无界高度父组件中保持居中布局。
- 新增长错误状态回归测试，在 390×320 固定视口内滚动不再触发 RenderFlex overflow。

正式 Android、Web、Windows、macOS 与 unsigned iOS 结果由 `main` CI 和 `v0.7.2` Release workflow 生成；本机不保留构建孤儿文件。

## 0.7.3 影片播放与阅读器体验修复

本版本没有在本机生成正式安装包，五端产物继续由 GitHub Actions 构建。

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，74 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 42 tests passed
```

真实接口只读探测：

- `/videos?video_type=video` 返回的列表条目仍可能带有 `video_type=movie`。
- `/videos?video_type=cos` 返回的列表条目也存在同样的错误覆盖。
- 客户端已改为使用当前标签 `movie/video/cos` 请求详情；对应 Widget 测试验证 `video` 与 `cos` 不会退回 `movie`。
- 视频详情存在 `http://` m3u8 地址；同一主机 HTTPS 返回 200、`Content-Type: application/vnd.apple.mpegurl` 和 `Access-Control-Allow-Origin: *`。
- 播放器会把 HTTP 媒体地址升级到 HTTPS，解决 HTTPS Web 页面 mixed content 拦截。
- HLS.js 1.6.15 light 已内置到 `web/vendor/hls.light.min.js`，许可证保存在 `web/vendor/hls.js.LICENSE`。

页面与阅读器验证：

- 主标签新增访问历史；首页/分类进入“我的”后，系统返回会回到上一标签而不是固定回首页。
- 阅读器顶部/底部控制层不再占满整屏高度，返回、章节、设置、模式和适配按钮的点击区域与视觉位置一致。
- 阅读器固定使用深色主题，控制层改为渐变浮层；阅读设置使用可滚动深色面板，小屏不再溢出。
- 阅读器回归测试在 390×844 视口验证 dark theme、关键控件、进度条和回调。

正式 Android、Web、Windows、macOS 与 unsigned iOS 结果由 `main` CI 和 `v0.7.3` Release workflow 生成。

## 0.7.4 页面切换视觉冻结修复

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，74 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 43 tests passed
```

- 复现结构：失焦页面的 `TickerMode(enabled: false)` 包住了 Tab 的 `AnimatedOpacity`，旧页面透明度动画冻结在 `1`。
- 修复结构：`AnimatedOpacity` / `AnimatedSlide` 保持在 `TickerMode` 外层；`TickerMode` 只包裹页面内容，继续暂停隐藏页内部动画。
- 回归测试读取旧页面的 `RenderAnimatedOpacity`：切换开始后中途透明度小于 `1`，动画结束后为 `0`，新页面目标透明度为 `1`。

正式五端产物由 `main` CI 和 `v0.7.4` Release workflow 生成。

## 0.7.5 收藏夹筛选与个人中心完善

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，74 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 46 tests passed
```

- 登录后读取 `/favorite` 返回的 `folder_list`，在“我的 → 收藏”显示“全部收藏”和自定义收藏夹。
- 切换收藏夹时清除旧收藏缓存并重新请求对应 `folder_id`，空列表使用独立空状态。
- 文件夹列表接口失败时保留默认收藏；单文件夹请求失败时展示可重试错误，不污染其他标签页。
- 刷新顺序调整为先读取文件夹清单、再加载当前收藏，避免已删除文件夹造成错位数据。
- Widget 回归覆盖收藏夹切换、接口失败降级、单文件夹读取失败、390px 手机和 1440px 桌面布局。

正式五端产物由 `main` CI 和 `v0.7.5` Release workflow 生成。

## 0.7.6 个人中心内容库分页完善

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，74 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 49 tests passed
```

- 个人中心收藏和追漫在接近底部时加载下一页，按漫画 ID 去重。
- 分页失败后暂停滚动自动重试，只允许用户点击“加载失败，点此重试”再次请求，避免底部循环请求。
- 收藏、追漫和收藏夹各自维护页码和到底状态；切换标签或收藏夹不会复用错误页。
- 回归测试覆盖收藏分页去重、追漫独立分页、加载失败重试和切页隔离。

正式五端产物由 `main` CI 和 `v0.7.6` Release workflow 生成。

## 0.7.7 游戏库分页与内容浏览完善

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，74 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 51 tests passed
```

- 游戏库按 `/allgames` 的 `page` 参数追加数据，按游戏 ID 去重。
- 第一页内容不足一屏时显示“加载更多”按钮；内容足够时接近底部自动加载。
- 分类切换会重置页码、回到顶部并使旧请求失效，避免旧分类覆盖新列表。
- 加载失败后暂停自动请求，只通过用户点击“加载失败，点此重试”重新请求。
- 回归覆盖游戏分页、分类重置、重复项、失败重试和到底状态。

正式五端产物由 `main` CI 和 `v0.7.7` Release workflow 生成。

## 0.7.8 主页面切换稳定性修复

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，74 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 53 tests passed
```

- 复现结构：旧实现让旧页和新页在同一 `Stack` 中交叉淡出；低帧率或 Web 平台视图不遵守透明度合成时，旧画面会继续覆盖新页，而命中测试已经交给新页。
- 新结构：主标签切换首帧将旧页设为 `Offstage`，同时继续用 `TickerMode` 暂停隐藏页内部动画，并用 `RepaintBoundary` 隔离各页重绘。
- 新进入页面使用 190ms 轻量位移入场；旧页不参与动画，不再存在视觉层与点击层短暂或持续错位。
- 页面首次访问后仍保持挂载，个人中心已加载数据和滚动位置在切换后保留。
- Widget 回归覆盖：切换首帧旧页不可见、快速连续切换只保留最终页面、个人中心滚动位置跨标签保持、四项底部导航与系统返回历史。

正式五端产物由 `main` CI 和 `v0.7.8` Release workflow 生成。

## 0.7.9 小说收藏与阅读闭环

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，74 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 62 tests passed
```

- 只读探测 `/novel_favorites?page=1&folder_id=0&o=mr` 返回 200，数据键为 `list/folder_list/total/count`；测试账号当前小说收藏为空，没有执行收藏写入。
- APK 静态代码确认 `novel_favorites_folder` 是收藏夹编辑 POST 接口，不是列表接口；收藏夹清单来自 `/novel_favorites` 的 `folder_list`。
- `/novel?nid=102` 返回 `is_favorite` 与 `liked` 字段，客户端已纳入小说详情模型。
- Widget 回归覆盖游客提示、收藏夹切换、分页去重、加载失败暂停与手动重试、空收藏、初始错误恢复、390px 手机与 1440px 桌面布局。
- 详情页测试覆盖登录后收藏、再次点击取消收藏，以及游客点击收藏只打开登录面板。

正式五端产物由 `main` CI 和 `v0.7.9` Release workflow 生成。

## 0.8.0 小说互动与评论完善

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，74 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 65 tests passed
```

- 小说详情显示官方 `liked/likes` 状态；点赞与漫画共用 `/like` POST 表单 `{id}`，点击后即时更新数量。
- 小说评论使用 `/forum?mode=novel&nid=<id>` 读取，评论面板支持分页去重、加载更多失败暂停和手动重试。
- 评论发送使用 `/comment` 表单 `{comment,nid}`；登录用户发送后刷新第一页，游客先登录后继续发送。
- 评论面板分页同时应用于漫画和小说详情，避免只修复小说入口而让共用组件继续保留旧问题。
- Widget 回归覆盖点赞/取消点赞、评论分页、加载更多失败重试、登录发送、游客登录提示和 320px 紧凑手机布局。

正式五端产物由 `main` CI 和 `v0.8.0` Release workflow 生成。

## 0.8.1 小说收藏夹管理完善

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，74 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 68 tests passed
```

- APK 静态代码确认 `/novel_favorites_folder` 使用 POST 表单 `{type,folder_id,folder_name,nid}`，操作类型为 `add/edit/del`。
- 收藏管理面板支持创建、重命名和删除；空名称被前置拦截，删除前要求确认。
- 写接口失败时面板保持可用并展示官方/网络错误；成功后重新读取 `/novel_favorites` 的 `folder_list`。
- 删除当前筛选收藏夹后会回退到“全部收藏”，避免继续请求不存在的 folder_id。
- Widget 回归覆盖新建、重命名、删除、空名称校验、写失败、桌面布局和管理面板保持。

正式五端产物由 `main` CI 和 `v0.8.1` Release workflow 生成。

## 0.8.2 小说发现筛选完善

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，75 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 70 tests passed
```

- 官方 `/novels` 只读探测：`o=mr` 首条为 `102`，`o=mv` 首条为 `13`，`o=mp` 首条为 `31`，确认排序参数生效。
- 同一接口的 `t=w`、`t=m` 当前返回 0 条；客户端将其作为合法空筛选，而不是网络失败。
- 请求构造测试确认 `t` 筛选值不会被请求时间戳覆盖，时间戳改由独立 `_` 参数承载。
- Widget 回归覆盖 320px 横向筛选条、时间筛选空状态和筛选切换后的第一页重置。

正式五端产物由 `main` CI 和 `v0.8.2` Release workflow 生成。

## 0.8.3 主页面切换稳定修复

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，75 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 70 tests passed
```

- 复现条件：从“我的”切换首页、分类或影片后，旧页面仍被合成层保留在屏幕上，而底部导航和新的命中测试已经指向目标页面。
- 修复结构：主容器改用 `IndexedStack`，由 `RenderIndexedStack` 只绘制 `index` 对应子页；不再使用手工 `Stack + Offstage`、整页 `SlideTransition` 或页面级 `RepaintBoundary`。
- 隐藏页仍保持挂载，`TickerMode` 暂停内部动画，`IgnorePointer` 和 `ExcludeSemantics` 同步退出交互与语义；返回后保留已加载数据、分页和滚动位置。
- Widget 回归覆盖切换首帧、快速连续切换、个人中心滚动位置、桌面快捷键和四项导航。
- 320px、390px 与 1440px 布局测试通过；未在本机生成 APK/IPA，五端产物交给 GitHub Actions。

正式五端产物由 `main` CI 和 `v0.8.3` Release workflow 生成。

## 0.8.4 创作库与沉浸浏览

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，79 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 89 tests passed
```

- APK 静态分析和只读接口确认创作库五个端点：`creator_author`、`creator_work`、`creator_author_work`、`creator_work_info`、`creator_work_info_detail`。
- 模型兼容直接 `data`、嵌套 `data.data`、字符串/数字 `total`、空 filters、相对/绝对图片地址和缺失相关作品。
- Widget 回归覆盖作者分页失败暂停与同页重试、创作来源快速切换失效旧请求、作者/作品空状态、作者详情筛选、作品正文、图片顺序、图片浏览器、相关作品可选失败和我的页/命令面板入口。
- 320px、390px、1440px 下作者列表、作者主页、作品详情和图片浏览器均通过布局检查；未在本机生成 APK/IPA，五端产物交给 GitHub Actions。

正式五端产物由 `main` CI 和 `v0.8.4` Release workflow 生成。

## 0.8.5 漫画收藏夹管理与归档

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，80 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 92 tests passed
```

- APK 静态代码确认 `/favorite_folder` 使用 POST 表单 `{type,folder_id,folder_name,aid}`；`type` 支持 `add/edit/move/del`，官方界面移动时使用自定义收藏夹 `FID`。
- 个人中心收藏夹横向条新增固定管理入口，即使没有自定义收藏夹也能创建第一个夹。
- Widget 回归覆盖新建、重命名、删除、空收藏夹管理入口、操作失败保留默认收藏库、详情页移动和成功后的列表刷新。
- 删除当前筛选收藏夹会回到全部收藏；没有自定义收藏夹时详情页不发送无效移动请求。
- 未在本机生成 APK/IPA，五端产物交给 GitHub Actions。

正式五端产物由 `main` CI 和 `v0.8.5` Release workflow 生成。

## 0.8.6 评论回复与楼中楼阅读

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，80 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 94 tests passed
```

- APK 静态代码确认论坛主评论在 `replys[]` 返回楼中楼；回复项使用 `CID`、`nickname`、`photo`、`content`、`addtime`、`expinfo.level` 等字段，发送回复时向 `/comment` 提交主评论 `CID` 作为 `comment_id`。
- 回复展开只改变当前卡片状态，不影响主评论分页、去重和失败重试。
- Widget 回归覆盖楼中楼展开/收起、回复目标胶囊、取消回复、`comment_id` 发送和成功后清空目标。
- 漫画和小说评论共用回复面板；游客发送前仍走官方登录流程，验证码/风控由服务端返回。

正式五端产物由 `main` CI 和 `v0.8.6` Release workflow 生成。

## 0.8.7 本人评论删除

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，80 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 97 tests passed
```

- APK 静态代码确认本人主评论和回复仅在 `UID === memberInfo.uid` 时显示删除入口；删除请求使用目标 `CID` 作为 `comment_id`，并携带 `aid`、`bid`、`nid` 上下文。
- 主评论与楼中楼回复分别使用各自的 `CID` 删除，不会误删父评论或相邻回复。
- Widget 回归覆盖本人主评论删除、本人回复删除、确认弹窗、请求字段和删除后刷新。
- 服务端拒绝或网络失败时展示错误并保留原评论；游客没有删除入口。
- 未在本机生成 APK/IPA，五端产物交给 GitHub Actions。

正式五端产物由 `main` CI 和 `v0.8.7` Release workflow 生成。

## 0.8.8 任务奖励领取

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，80 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 100 tests passed
```

- APK 静态代码确认任务奖励领取使用 POST `/coin` 表单 `{uid,task_id}`；`/tasks` 只读列表支持任务类型/筛选参数。
- 可领取任务卡片新增确认弹窗、请求中进度和“领取奖励”按钮；成功后刷新任务列表。
- Widget 回归覆盖成功领取、失败保留可领取状态、稳定卡片标识和登录后任务页渲染。
- 任务模型兼容官方 `done` 完成字段；已领取任务不再显示领取入口。
- 任务称号/徽章选择仍保持只读边界，未伪造兑换结果。

正式五端产物由 `main` CI 和 `v0.8.8` Release workflow 生成。

## 0.8.9 主页面切换与 Web 图片平台视图

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，80 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 100 tests passed
```

- 主标签从会同时布局所有已访问页面的 `IndexedStack` 改为禁用滑动的懒加载 `PageView`；切换时只让当前页参与布局、绘制和命中测试。
- 首页、分类、影片和我的均声明 KeepAlive，返回原标签后继续保留滚动位置、分页游标、筛选条件和已加载内容。
- Widget 回归覆盖旧页首帧不可点击、新页立即可命中、快速连续切换、系统返回历史、桌面数字快捷键和我的滚动位置恢复。
- Web 封面改用 `WebHtmlElementStrategy.prefer`，由 Flutter 引擎管理无 CORS 的 HTML `<img>`；业务代码不再为每张封面注册独立 `HtmlElementView`。
- Web 端暂停封面 Hero 飞行，避免 HTML 图片平台视图在详情页返回后停留到新的主页面或路由之上。
- 未在本机生成 APK/IPA；最终五端构建和 Pages 部署交给 GitHub Actions。

## 0.8.10 任务中心、称号与徽章

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，80 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 104 tests passed
```

- 解包 APK 的 React/Capacitor 资源确认：任务页 GET 使用 `/tasks?type=title|badge|coin|exp&filter=my|all`。
- 确认 `changeTasks` 写入同一个 `/tasks` POST，表单字段为 `{type,uid,task_id}`；`tasksBuy` 使用 `/coin` POST，表单字段为 `{uid,task_id}`，官方页面只在徽章全部分类中用于购买。
- 实际只读接口样本确认字段：`name`、`content`、`coin`、`rule_data.unique/value`、`percent`、`done`；称号当前值来自账号的 `level_name`，不是任务列表的 `selected` 字段。
- JCoin/EXP 任务只展示官方进度，不发送领取请求；测试账号未执行任何 JCoin 消耗或徽章购买写操作。
- Widget 回归覆盖四分区、称号切换确认、徽章购买成功/失败、进度归一化和写失败保留状态。
- Web 端线路连接失败现在会继续尝试后续安全线路，不再因首个 host 失败直接终止任务列表请求。
- 未在本机生成 APK/IPA；最终五端构建和 Pages 部署交给 GitHub Actions。

## 0.8.11 一番赏抽取

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，80 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 108 tests passed
```

- APK 静态分析确认 `bonus_draw` 是 GET 请求，查询参数为 `{id,times}`，`times` 只使用 1 或 10。
- 抽取结果读取官方 `serials[].code`，并兼容字符串序号；余额、库存字段为 `coin/sold/remain`。
- 抽取按钮先检查登录态、JCoin 余额和剩余库存，确认后才发请求；请求期间锁定操作。
- `_request` 的写操作重试次数改为可配置，`bonus_draw`、任务称号切换和徽章购买固定只尝试一次，避免重复扣币。
- Widget 回归覆盖单抽确认、结果序号、余额展示、结果关闭和失败后按钮恢复。
- 未在测试账号执行真实付费抽取；真实 JCoin 消耗仍由用户点击确认后的官方服务器决定。
- 未在本机生成 APK/IPA；最终五端构建和 Pages 部署交给 GitHub Actions。

## 0.8.12 标签屏蔽

```text
dart format --output=none --set-exit-if-changed lib test -> 通过，81 files checked
flutter analyze --no-pub                                  -> No issues found
flutter test --no-pub                                     -> 112 tests passed
```

- APK 静态分析确认 GET `/tag_block?action=form` 返回 `editable/unlocked/level/level_ok/lock_reason/tag_list/saved_tags/confirm_next_preview` 等状态。
- 确认保存使用 JSON POST `/tag_block`，请求体为 `{tags:[...]}`；不发送表单或自动重试。
- 等级低于 8、冷却期、未登录和保存失败均有独立状态；失败不清空本地开关选择。
- Widget 回归覆盖开关保存、等级锁定和保存失败恢复；模型覆盖屏蔽标签与冷却字段。
- 未在测试账号执行标签屏蔽写操作，避免改变账号的官方过滤状态。
- 未在本机生成 APK/IPA；最终五端构建和 Pages 部署交给 GitHub Actions。

### 阅读器原生控制层复验

- 复现确认顶部控制层曾被父级 `StackFit.expand` 强制拉满整屏，返回键实际位于屏幕中部；修复后顶部锚定层高度为内容所需的 68dp，返回键位于安全区顶部。
- 底部控制层移除页面级灰色渐变与三项描边胶囊，改为 96% 不透明深色圆角面板；页码、百分比、全宽进度条和阅读动作分层展示。
- 390×844 手机视口验证三个阅读动作触控高度均不小于 48dp；320×568、844×390 横屏和 1440×900 桌面视口均无布局异常。
- 桌面端底部面板自动限制为 780px 居中悬浮，手机端贴底铺满并保留底部安全区。
- 使用临时 Widget 截图检查 390×844 和 1440×900 布局，验证后已删除临时测试与截图文件。

## 0.8.13 原生视频播放器

- 修复整屏手势层包裹控制栏导致播放、静音和进度条点击与父级手势竞争的问题；画面手势层现在位于控制层下方。
- 修复视频播放中隐藏控制栏后中央仍显示暂停大按钮的问题；中央按钮只在暂停或播放结束时出现。
- 新增进度条缓冲区间、静音状态、播放结束重播、双击左右区域快退/快进 10 秒和反馈胶囊。
- Web 自动播放静音时音量图标同步为静音态；手动静音在暂停、恢复和继续播放后保持。
- 新增 8 项视频播放器 Widget 回归，覆盖播放/暂停、中央按钮、缓冲、双击跳转、静音、倍速、拖动进度、结束重播、初始化失败重试、320×568 手机、844×390 横屏、1440×900 桌面和 1.6 倍字体。
- 使用临时 Widget 截图检查手机播放态与桌面暂停态，验证后已删除临时测试和截图文件。

## 0.8.14 原生图集浏览器

- 创作库原图集页改为可复用 `JmImageGalleryPage`，画面点击与顶层返回、适配、翻页按钮使用独立手势层。
- 新增 4 秒自动隐藏、单击恢复、双击 2.5x 缩放、屏幕/填充切换、页码与缩放状态、相邻图片预热和失败重试。
- 桌面宽度显示左右翻页按钮，手机使用底部悬浮页码；空图集保留明确返回入口。
- 新增 8 项图集 Widget 回归，覆盖自动隐藏/恢复、滑动翻页、适配切换、双击缩放、桌面箭头、返回、空图集、320px 手机和 1.6 倍字体。
- 同一组 8 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- 使用临时 Widget 截图检查 390×844 手机和 1440×900 桌面图集布局，验证后已删除临时测试和截图文件。

## 0.8.15 影片系列与续播

- 影片详情新增官方 `videoSeries` 系列区，当前影片与后续条目使用现有媒体卡片展示，选择条目后替换当前详情路由。
- 新增 `JmVideoProgressStore`，以影片 ID 为键保存本地播放位置；暂停、拖动、退出、切后台和每 5 秒自动保存。
- 再次打开影片时恢复到上次位置，并显示“已从 mm:ss 继续播放”提示；片头 5 秒内或距离结尾 8 秒内自动清理进度。
- 新增 2 项视频续播 Widget 回归、3 项进度存储单元测试和 1 项影片系列跳转回归。
- 视频与进度存储共 13 项测试在 Flutter Web Chrome 平台通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 135 项全部通过。

## 0.8.16 原生小说阅读器

- 新增独立 `JmNovelReaderPage`，顶部/底部控制层通过正文点击切换，4 秒后自动隐藏；指针移动阈值避免滚动或长按选择误触。
- 新增目录底部面板，覆盖当前章节、NEW、需登录和需购买状态；240 章目录在 320×568、1.6 倍字体下可滚动且无布局异常。
- 新增 `JmNovelReaderStore`，按小说 ID 保存章节 ID、章节序号和滚动比例；详情页按上次章节显示“继续阅读”，并在切后台、滚动、切章和退出时保存。
- 新增浅色、护眼、深色主题和字号、行距、段间距设置，修改立即预览并通过 SharedPreferences 持久化。
- 正文按单换行/段落解析，长段落在句读处拆分；桌面正文限制约 860px 舒适阅读宽度，手机和横屏保持自适应间距。
- `test/jm_novel_reader_test.dart` 共 17 项测试，覆盖成功、失败重试、空章节、锁定目录、首尾边界、目录切章、设置持久化、章节/滚动恢复、滚动保存、沉浸控制层、返回保存、长目录、320×568、844×390、1440×900 和 1.6 倍字体。
- 同一组 17 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- 临时 Widget 截图检查 390×844 手机与 1440×900 桌面布局，确认桌面正文居中限宽；检查后删除临时测试和截图。
- `dart format --output=none --set-exit-if-changed lib test` 通过，89 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 152 项全部通过。
- 未在本机生成 APK/IPA；五端产物继续交给 GitHub Actions。

## 0.8.17 原生专栏阅读器

- 修复专栏详情只使用列表摘要、从未请求完整 `/blog?id=` 的问题；进入详情后先展示可用预览，再替换为完整正文。
- 新增原生图文解析器，保持段落与内嵌图片顺序，支持 `src`、`data-src`、`data-original`、协议相对地址和相对图床路径，并过滤脚本、样式、注释、`data:` 占位图及不安全协议。
- 新增 `JmBlogDetailPage`，支持浅色、护眼、深色主题，字号/行距持久化，下拉刷新，阅读进度线，以及按专栏 ID 保存和恢复滚动比例。
- 正文图片和封面均可点击进入现有沉浸式图集；完整正文请求失败时保留列表预览并提供重试。
- 专栏列表新增分页失败暂停、手动重试和 320px 大字体上下堆叠卡片。
- `test/jm_blog_reader_test.dart` 共 17 项测试，覆盖解析顺序、安全过滤、完整拉取、失败预览、图集跳转、空态、设置、续读、返回保存、分页重试和多端布局。
- 同一组 17 项测试在 VM 与 Flutter Web Chrome 平台均通过；另新增 1 项 `/blogs` 与 `/blog` 请求参数契约测试。
- 临时 Widget 截图检查 390×844 手机与 1440×900 桌面长文布局，检查后删除临时测试和截图。
- `dart format --output=none --set-exit-if-changed lib test` 通过，93 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 170 项全部通过。
- 未在本机生成 APK/IPA；五端产物继续交给 GitHub Actions。

## 0.8.18 统一阅读历史

- `JmReadingPosition` 新增 `kind` 与 `progress`，旧版漫画 JSON 缺少类型时默认迁移为漫画，历史按最后阅读时间倒序并最多保留 50 条。
- 漫画、小说和专栏现在写入同一份最近阅读；首页继续阅读、个人中心最近阅读和最近阅读页共享该数据。
- 新增共享恢复入口：漫画直接进入阅读器，小说先请求详情并定位保存章节，专栏直接打开完整图文详情页。
- 新增原生历史卡片，显示类型、封面、标题、章节/百分比、进度条、相对时间和单条移除；游客可查看本机历史。
- 单条删除和清空历史会同步清理漫画、小说与专栏对应的本机进度，避免历史已删除但阅读器仍从旧位置恢复。
- `test/jm_reading_history_test.dart` 共 12 项测试，覆盖旧数据迁移、三种内容去重与持久化、模块进度清理、小说/专栏写入、滚动进度、历史恢复、游客个人中心和多端布局。
- 同一组 12 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- 临时 Widget 截图检查 390×844 手机与 1440×900 桌面历史列表，检查后删除临时测试和截图。
- `dart format --output=none --set-exit-if-changed lib test` 通过，96 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 182 项全部通过。
- 未在本机生成 APK/IPA；五端产物继续交给 GitHub Actions。

## 0.8.19 漫画阅读器稳帧与模式同步

- 纵向阅读从 `ListView` 比例估算改为 `ScrollablePositionedList 0.3.8`，当前页按实际绘制边界计算；末页额外识别真实滚动终点，短页和不等高画页不会误停在前一页。
- 横向与纵向共用 `_setReaderMode`；模式切换在下一帧等待目标列表或 PageView 挂载后恢复当前画页，并统一持久化阅读方式和画页适配。
- 顶部章节服务按 `sort` 排序，新增上一话/下一话直达按钮；首尾章节禁用无效操作，切章前保存当前页。
- 桌面端新增方向键、PageUp/PageDown 翻页，空格切换控制层，Esc 返回。
- `test/jm_reader_test.dart` 10 项覆盖越界页钳制、失败重试、模式双向同步、偏好持久化、真实布局页定位、章节边界、键盘导航、320×568、844×390、1440×900 和 1.6 倍字体。
- 同一组 10 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，97 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 192 项全部通过。
- 未在本机生成 APK/IPA/Web zip；五端正式产物继续交给 GitHub Actions。

## 0.8.20 漫画阅读器缩放与下一话预取

- 新增 `JmZoomableImage` 阅读画布，横向模式支持双击在点击位置放大 2.5 倍、双指 1–4 倍连续缩放，再次双击恢复原始比例。
- 缩放倍率显示在原生底部控制栏；翻页、纵横模式切换、画幅适配切换和章节替换都会复位 Transform。
- 单指点击通过独立 Pointer Listener 记录位置，单击左右区域翻页、中央区域切换控制栏，避免缩放手势抢占原生点击。
- 接近章节末尾两页时自动预取下一话 `getRead` 数据与最多 6 张图片；同一章节只预取一次，遵循预加载开关，失败不阻塞当前章节。
- `test/jm_reader_test.dart` 扩展为 14 项，覆盖双击、双指、倍率、复位、单击翻页、模式同步、章节边界、下一话预取、键盘和四端布局。
- 同一组 14 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，98 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 196 项全部通过。
- 未在本机生成 APK/IPA/Web zip；五端正式产物继续交给 GitHub Actions。

## 0.8.21 纵向沉浸缩放与返回分层

- 纵向阅读画页支持双击进入独立沉浸查看层，复用当前章节的正常画页、切片 ID 和图片构建器，避免显示未还原的原始切片。
- 查看层支持双击 2.5 倍、双指 1–4 倍缩放，并显示当前页、总页数和实时倍率。
- 关闭按钮、`Esc`、Android 系统返回和 iOS 返回手势通过 `PopScope` 优先关闭查看层；再次返回才退出阅读器。
- 进入查看层会暂停主控制栏自动隐藏，退出后恢复控制栏并重新开始 4 秒隐藏计时。
- `test/jm_reader_test.dart` 扩展为 16 项，覆盖横向缩放、纵向沉浸查看、倍率、关闭按钮、Esc、系统返回、章节预取、键盘与四端布局。
- 同一组 16 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，98 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 198 项全部通过。
- 未在本机生成 APK/IPA/Web zip；五端正式产物继续交给 GitHub Actions。

## 0.8.22 视频播放偏好与移动横屏

- 新增 `JmVideoPreferencesStore`，全局保存倍速与静音；读取到不支持的历史倍速时归一为 `1x`。
- 播放器初始化顺序调整为恢复倍速/静音、恢复续播位置、自动播放，确保偏好先于播放生效。
- Android/iOS 顶部增加横竖屏切换按钮，Web 与桌面端隐藏；退出播放器时恢复系统方向设置。
- 视频播放器和影片详情的外部完整版入口增加无效 URI、打开失败和异常反馈。
- `test/jm_video_player_test.dart` 13 项与 `test/jm_video_preferences_store_test.dart` 3 项全部通过。
- 视频播放器与偏好存储 16 项测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，100 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 204 项全部通过。
- 未在本机生成 APK/IPA/Web zip；五端正式产物继续交给 GitHub Actions。

## 0.8.23 影片系列连续播放

- 播放器结束态在重播操作下显示下一集标题与原生按钮，只在 `videoSeries` 中存在真实后续条目时出现。
- 新增 `JmVideoPlayerDecision.nextEpisode` 结果协议；播放器退出时回传选择，由影片详情替换到下一集。
- 下一集详情支持 `autoPlay`，加载成功后自动打开播放器，形成连续观看闭环。
- 系列当前条目、完整版地址均为空时，播放按钮显示“当前影片没有可播放地址”。
- `test/jm_video_player_test.dart` 14 项、视频偏好存储 3 项和系列详情自动播放 1 项全部通过。
- 视频播放器 14 项与系列详情测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，100 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 206 项全部通过。
- 未在本机生成 APK/IPA/Web zip；五端正式产物继续交给 GitHub Actions。

## 0.8.24 视频观看历史

- 新增 `JmVideoHistoryEntry` 与 `JmVideoHistoryStore`：保存内容 ID、标题、封面、类型、播放位置、总时长和更新时间，最多 30 条并按最近观看倒序。
- 播放器保存续播进度时同步写入观看历史；已看完、片头和接近结尾的记录自动移除。
- 影片页使用 CustomScrollView，顶部展示“继续观看”卡片，点击可进入详情并自动续播，支持单条移除。
- 影片列表加载失败时，本地继续观看历史仍然保留展示和恢复入口。
- `test/jm_video_history_store_test.dart` 3 项、播放器历史写入 1 项和影片页历史/离线测试 2 项全部通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，102 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 212 项全部通过。
- 未在本机生成 APK/IPA/Web zip；五端正式产物继续交给 GitHub Actions。

## 0.8.25 个人中心最近观看

- “我的内容”新增第四段“最近观看”，游客无需登录即可读取本机 `JmVideoHistoryStore`。
- 视频历史卡片抽成 `JmVideoHistoryCard`，影片页与个人中心复用同一封面、进度、剩余时长和移除交互。
- 点击个人中心历史卡片可进入详情并自动续播；移除后立即刷新空状态。
- “我的内容”标签使用紧凑模式，在 320×568、1.4 倍字体下可滚动、可点击且无溢出。
- 新增游客个人中心最近观看、紧凑大字体、移除和空状态测试。
- 相关测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，103 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 213 项全部通过。
- 未在本机生成 APK/IPA/Web zip；五端正式产物继续交给 GitHub Actions。

## 0.8.26 首页继续观看

- 首页读取 `JmVideoHistoryStore`，在移动端和桌面端分别渲染独立“继续观看”横向轨道。
- 视频卡片复用 `JmVideoHistoryCard`，点击进入详情并自动续播，支持单条移除。
- 继续阅读与继续观看保持独立轨道，不会将漫画/小说/专栏历史与视频历史混合。
- 首页刷新、打开详情返回后都会同步重新读取观看历史。
- 新增移动端首页继续观看、桌面端继续观看与移除测试。
- 相关测试在 VM 与 Flutter Web Chrome 平台均通过。
- `dart format --output=none --set-exit-if-changed lib test` 通过，103 个文件无变更。
- `flutter analyze --no-pub` 无问题。
- `flutter test --no-pub` 215 项全部通过。
- 未在本机生成 APK/IPA/Web zip；五端正式产物继续交给 GitHub Actions。
