abstract final class JmAppMetadata {
  static const String version = '0.3.0';
  static const String build = '3';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '远程公告、影片播放器与沉浸阅读版';
  static const List<String> releaseNotes = [
    '新增 GitHub 远程公告中心和在线更新检查。',
    '新增影片列表、详情与自定义视频播放器。',
    '重做漫画阅读器的沉浸式控制栏、进度和阅读模式。',
    'Web 端新增 Cloudflare CORS 中继构建配置。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
