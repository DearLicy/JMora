abstract final class JmAppMetadata {
  static const String version = '0.8.15';
  static const String build = '33';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '影片系列与续播版';
  static const List<String> releaseNotes = [
    '影片详情新增官方视频系列入口，切换系列时替换当前详情页，避免连续观看堆积重复路由。',
    '视频播放进度按影片 ID 本地保存，暂停、拖动、退出、切后台和定时播放时自动更新，再次打开显示续播位置。',
    '接近结尾或刚开头时自动清理过期进度，避免下次从片尾或无效位置继续。',
    '视频续播提示、系列卡片和详情页均保持手机、桌面、Web 和放大字体布局。',
    '图集浏览器、阅读器、标签屏蔽及全部既有功能继续保留。',
    '版本提升到 0.8.15+33，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
