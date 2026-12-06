abstract final class JmAppMetadata {
  static const String version = '0.8.26';
  static const String build = '44';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '首页继续观看版';
  static const List<String> releaseNotes = [
    '首页新增移动端与桌面端“继续观看”轨道，直接展示本机最近电影、视频和写真。',
    '点击首页观看卡片可进入对应详情并自动续播，支持进度、剩余时长和单条移除。',
    '继续阅读和继续观看并列但不混用数据，漫画/小说/专栏与视频保持各自清晰的恢复入口。',
    '首页刷新会同步重新读取视频历史，观看记录与影片页、个人中心共享同一份本机数据。',
    '新增移动端、桌面端、移除和 Chrome 回归，并保持影片页、个人中心与播放器验证。',
    '版本提升到 0.8.26+44，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
