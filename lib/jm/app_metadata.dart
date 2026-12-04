abstract final class JmAppMetadata {
  static const String version = '0.5.0';
  static const String build = '6';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '功能补全与自适应 UI 版';
  static const List<String> releaseNotes = [
    '新增周榜、专栏、讨论区、游戏库、小说、一番赏和任务入口。',
    '搜索新增热门标签、搜索历史和随机推荐。',
    '重做“我的”页面与手机底部导航，选中态完整包住图标和文字。',
    '新增完整设置页：外观、语言、线路、阅读器、预加载、缓存、通知与更新。',
    '漫画详情升级为 Web/桌面双栏沉浸式布局，阅读器改为自定义悬浮控制栏。',
    '新增评论读取、剧透遮罩、登录后评论发送和官方下载信息入口。',
    '新增阅读历史、章节切换、阅读偏好持久化和收藏夹筛选。',
    '保留在线更新与远程公告，并继续使用 Actions 构建五端产物。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
