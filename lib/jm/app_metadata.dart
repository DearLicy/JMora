abstract final class JmAppMetadata {
  static const String version = '0.7.6';
  static const String build = '14';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '个人中心内容库分页完善版';
  static const List<String> releaseNotes = [
    '个人中心收藏和追漫新增滚动分页，自动加载下一页并按漫画 ID 去重。',
    '增加“正在加载更多 / 加载失败，点此重试 / 已经到底了”状态，失败后不会自动无限重试。',
    '收藏、追漫和收藏夹分页状态彼此隔离，切换标签或收藏夹不会串页。',
    '新增收藏分页去重、追漫独立分页、加载失败重试和切页隔离测试。',
    '版本提升到 0.7.6+14，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
