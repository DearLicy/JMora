abstract final class JmAppMetadata {
  static const String version = '0.4.0';
  static const String build = '5';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '五端自适应与原生体验版';
  static const List<String> releaseNotes = [
    '新增 GitHub 远程公告中心和在线更新检查。',
    '新增影片列表、详情与自定义视频播放器。',
    '重做漫画阅读器的沉浸式控制栏、进度和阅读模式。',
    'Web 端改用浏览器原生图片加载，封面和画页不再触发图床跨域。',
    '线路测速只接受可解密的真实 JSON，失败时自动重试并切换可用线路。',
    '新增 Windows 与 macOS 客户端，Web/电脑端采用侧栏与瀑布流布局。',
    '手机端导航、按压反馈和滚动动效改为更贴近原生应用的交互。',
    '新增封面、详情和漫画相邻页预加载，返回与继续阅读更顺滑。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
