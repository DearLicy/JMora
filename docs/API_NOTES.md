# JM APP 接口笔记

本文件记录 JMora 当前实现所依据的可复现接口事实。来源是 `JMComic3v2.1.14.apk` 的 Capacitor 前端、官网页面、参考项目和公开接口探测；没有把测试账号、代理凭据或登录 token 写入仓库。

## 请求头

```http
Tokenparam: <unix-seconds>,2.1.14
Token: md5("<unix-seconds>" + "185Hcomic3PAPP7R")
X-Requested-With: com.JMComic3.app
Accept: application/json
```

登录后额外发送：

```http
Authorization: Bearer <jwttoken>
Cookie: AVS=<s>
```

## 线路清单

APP 从以下地址获取 `newsvr-2025.txt`，文件内容是 AES-256-ECB 加密的 Base64。

```text
https://rup4a04-c02.tos-cn-hongkong.bytepluses.com/newsvr-2025.txt
https://rup4a04-c01.tos-ap-southeast-1.bytepluses.com/newsvr-2025.txt
https://rup4a04-c03.tos-cn-beijing.bytepluses.com.cn/newsvr-2025.txt
```

解密 key 是 `md5("diosfjckwpqpdfjkvnqQjsik")` 的 32 个 ASCII 字符，模式 `AES/ECB/PKCS7`。解出的 `jm3_Server` 是 `[host, label]` 列表。

首版测速使用：

```text
GET https://<host>/setting?lang=TW&t=<ts>
```

按请求耗时排序，并从成功返回的线路读取 `img_host`、`app_shunts` 和 `main_web_host`。

## 响应解密

正常接口返回：

```json
{"code":200,"data":"<base64>"}
```

`data` 使用当前请求时间戳对应的 key：

```text
key = ASCII(md5("<ts>" + "185Hcomic3PAPP7R"))
cipher = AES-256-ECB/PKCS7
```

`/chapter_view_template` 是例外，使用第二个 APP secret；首版阅读器不依赖该接口，而是直接使用 `/comic_read` 返回的画页。

## APP 路由与端点

Craft Anything 对 APK 内 `assets/public` 的静态 JS 应用图确认了 30 个路由和 83 个端点。路由包括：

```text
/
/blogs  /blogs/detail
/week
/search
/comic  /comic/detail  /comic/detail/download  /comic/detail/read
/library  /library/list  /library/list/detail
/categories
/forum
/movies  /movies/:id
/games
/member
/daily
/ichiban  /ichiban/:id
/novels  /novels/detail  /novels/detail/read
/contact
/pay
/test
```

APP 的接口常量映射位于 `main.e04c375d.js` 的 webpack 模块 `1142`，包括以下用户功能：

```text
setting, latest, latest_hanime, search, hot_tags, random_recommend,
categories, categories/filter, promote, promote_list, serialization,
album, chapter, comic_read, favorite, favorite_folder, watch_list,
like, daily, daily_chk, daily_list, daily_list/filter,
login, logout, register, confirm, forgot, useredit,
notifications, notifications/unreadCount, album_tracking, album_sertracking,
videos, videos/filter, video, novels, novel, novelchapters, search_novels,
novel_favorites, novel_favorites_folder, like, comment,
blogs, blog, forum, allgames, game, bonus, bonus_detail, bonus_draw, bonus_record,
week, week/filter, tasks, coin, tags_favorite, tags_favorite_update, tag_block,
creator_author, creator_work, creator_author_work,
creator_work_info, creator_work_info_detail,
album_download_2
```

## 已接入客户端的接口

```text
GET  /setting
POST /login
GET  /promote
GET  /latest
GET  /search
GET  /hot_tags
GET  /random_recommend
GET  /categories
GET  /categories/filter
GET  /week
GET  /week/filter
GET  /album
GET  /comic_read
GET  /favorite
POST /favorite_folder
GET  /watch_list
GET  /daily
POST /daily_chk
GET  /notifications
GET  /notifications/unreadCount
GET  /blogs
GET  /blog
GET  /forum
POST /like
GET  /allgames
GET  /game/<id>
GET  /novels
GET  /search_novels
GET  /novel_favorites
POST /novel_favorites
POST /novel_favorites_folder
GET  /novel?nid=<id>
GET  /novelchapters?nid=<id>&ncid=<chapter-id>
GET  /creator_author
GET  /creator_work
GET  /creator_author_work
GET  /creator_work_info
GET  /creator_work_info_detail
GET  /bonus
GET  /bonus_detail?id=<id>
GET  /tasks
POST /coin
GET  /videos
GET  /videos/filter
GET  /video
POST /comment
POST /comment_delete
GET  /album_download_2
```

`/novel_favorites` 使用 `page/folder_id/o` 读取 `{list,folder_list,total,count}`；收藏或取消收藏使用 POST 表单 `{nid}`。`/novel_favorites_folder` 是收藏夹编辑接口，POST 表单包含 `{type,folder_id,folder_name,nid}`，`type` 使用 `add/edit/del`；小说收藏夹清单仍由 `/novel_favorites` 的 `folder_list` 返回。

`/favorite_folder` 是漫画收藏夹编辑接口，POST 表单包含 `{type,folder_id,folder_name,aid}`。`type=add/edit/del` 用于新建、重命名和删除；`type=move` 时把 `aid` 对应的已收藏漫画移动到 `folder_id` 指定的自定义收藏夹。客户端使用删除确认、空名称校验和提交中禁用重复操作。

`/novels` 的排序参数 `o` 支持 `mr/mv/mp/tf`，时间参数 `t` 支持 `t/w/m`；客户端使用独立 `_` 参数做请求时间戳，避免覆盖筛选参数 `t`。

小说点赞与漫画共用 `/like` POST 表单 `{id}`；小说评论读取使用 `/forum?mode=novel&nid=<novel-id>&page=<page>`，发送评论使用 `/comment` 表单 `{comment,nid}`。

创作库接口全部为 GET 只读接口：

```text
/creator_author?page=<page>
/creator_work?page=<page>&language=<language>&source=<service>
/creator_author_work?id=<creator-id>&lang=<language>&source=<service>
/creator_work_info?id=<work-id>
/creator_work_info_detail?id=<work-id>
```

`/creator_author` 和 `/creator_work` 的列表主体在 `data.data.content`（网页/APP 包装不同，客户端同时兼容直接 `data.content`）；作者页作品列表在 `related_works`；作品详情正文、`images[]` 和 `total_page` 直接位于 `data`。作者头像、背景和作品图片均通过 `imageHost + path` 还原，正文按纯文本展示，图片按 `page` 排序。

`/blogs` 返回 `{list,count}`，列表项可能只带摘要；专栏详情必须再请求 `/blog?id=<blog-id>` 获取完整 `content`、图片和统计信息。`/forum` 在漫画详情中使用 `mode=comic&aid=<album-id>`，在小说详情中使用 `mode=novel&nid=<novel-id>`；`/week` 返回 `{categories,type}`，`/week/filter` 使用 `page/category/type`；`/allgames` 返回 `{games,hot_games,categories,games_total}`；`/novels` 返回 `{list,total}`；`/bonus` 返回 `{list,total,page,limit}`。

`/comment` 的表单字段为 `comment`、`aid`（漫画）或 `nid`（小说），回复时附加主评论的 `comment_id`。`/forum` 的主评论可在 `replys[]` 返回楼中楼，每项包含 `CID`、`nickname`、`photo`、`content`、`addtime` 和 `expinfo`。实际发送仍受官方登录态、验证码和站点规则约束。

`/comment_delete` 的表单字段为 `comment_id`、`aid`、`bid`、`nid`；删除主评论或回复时都使用目标项自己的 `CID`。客户端只在 `UID` 与当前登录用户一致时显示删除入口，并在提交前要求确认。

`/album_download_2?id=<album-id>` 在未登录时返回 `{status:"0",msg:"請先登入"}`；客户端只展示官方返回的下载信息，不绕过账号或付费权限。

`/tasks` 用于读取任务、进度、奖励和完成状态；可领取任务的奖励提交使用 POST `/coin` 表单 `{uid,task_id}`。客户端只在任务完成且未领取时显示领取入口，提交前要求确认，成功后刷新任务列表。

`/comic_read` 请求参数为 `id=<read-id>&express=off`。返回的 `images[]` 每项包含 `page` 和 `image`，`scramble_id` 用于画页切片还原。

`/daily_chk` 表单字段：

```text
user_id, daily_id            # 今日签到
user_id, daily_id, date      # 指定日期补签
```

补签次数由服务端返回的 `makeup_used` / `makeup_limit` 约束；客户端只把未签到且早于今天的日期标记为可点击。

收藏切换：

```text
POST /favorite    aid=<album-id>

data.status = ok
data.type   = add | edit | move | remove
```

`add/edit/move` 表示加入或移动收藏，`remove` 表示取消收藏。阅读器打开时还会调用：

```text
POST /watch_list  id=<album-id>
```

搜索排序参数：

```text
o = mr  最新
o = mv  浏览
o = tf  喜欢
o = tr  评分

t = a   全部时间
t = t   今日
t = w   本周
t = m   本月
```

通知：

```text
GET /notifications?page=1
GET /notifications/unreadCount
```

影片接口：

```text
GET /videos?page=1&video_type=movie&search_query=&sub_category=
GET /videos/filter?video_type=movie&lang=TW
GET /video?id=<vid>&video_type=movie
```

影片详情的 `video` 对象包含 `vid`、`title`、`photo`、`video_src`、`full_url`、`date`、`view`、`factory`、`characters`、`girls`、`description` 和 `tags`。`video_src` 可能是 MP4 或 `prvhls2` HLS 地址；Web 播放器对 HLS 使用 HLS.js，原生端使用平台播放器。

2026-12-05 只读探测补充：

- `/videos?video_type=video` 和 `/videos?video_type=cos` 的条目可能仍返回 `video_type=movie`。客户端必须以用户当前选择的标签作为列表和详情请求类型，不能信任条目中的 `video_type` 覆盖值。
- 部分 `/video` 详情会返回 `http://` 的 m3u8 地址。对应主机支持 HTTPS，且 m3u8 响应带 `Access-Control-Allow-Origin: *`；Web 在 HTTPS 页面播放前应把媒体 URL 升级为 HTTPS。
- Web HLS.js 使用仓库内 `web/vendor/hls.light.min.js`，避免外部 CDN 不可达导致播放器初始化失败。

## 画页切片

从 `comic_read.id` 和图片 URL 的文件名（不含扩展名）计算：

```text
if id < scramble_id: segments = 0
else if id < 268850: segments = 10
else:
  x = id < 421926 ? 10 : 8
  segments = (ord(md5(str(id) + filename)[-1]) % x) * 2 + 2
```

切片按从下到上的顺序重排，再绘制到新画布。实现位于 `lib/jm/widgets/jm_scrambled_image.dart`。

## 线路差异

在测试代理下，同一次 `/comic_read` 请求出现线路差异：

- 某些线路返回 HTTP 200，但 `images` 为空。
- 其他线路返回完整 `total_page` 与 `images`。
- 客户端会把空图片列表视为线路失败，自动尝试其他线路。

这解释了实现中为什么不能只相信 HTTP 状态码，也不能仅根据 `/setting` 成功就认定线路可阅读。

## 证据与限制

- APK SHA-256：`07303788fae2d027e3c8a4a1d766aacd5f4668f022bbc84a1fdb652ffaab66d3`
- 解析到的 APP 版本：`2.1.14`
- 入口页是 Capacitor WebView，实际业务代码位于 `assets/public/static/js`。
- Craft Anything 静态 JS 应用图证据：`ev_c372e619c4f2de0aa2c8f854df752a0e99960c7dd0e4fc0a09e50d35aad3512b`，覆盖 72 个源文件、30 个路由、83 个端点；该证据是静态图，不证明每个端点都成功或无需登录。
- 公开接口探测在多个 APP 线路间存在 500/502/401 差异；客户端仅把能解密且结构有效的响应当作成功，并回退到其他线路。
- 官网在测试网络返回 Cloudflare challenge；APP 的 `setting` 与业务接口可用，因此首版以 APP 接口为主，不依赖网页 DOM。
- 接口域名、图床域名和活动字段可能继续变化；实现保留了内置兜底线路和手动线路/图源切换。
- `/tasks`、`/favorite_folder`、`/tag_block`、`/album_download_2` 等账号相关端点在未登录时返回 401 或业务错误，不能据此断言目标不存在。
