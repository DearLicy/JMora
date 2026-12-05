abstract final class JmAppMetadata {
  static const String version = '0.8.1';
  static const String build = '19';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '小说收藏夹管理完善版';
  static const List<String> releaseNotes = [
    '小说收藏新增收藏夹管理入口，支持新建、重命名和删除自定义收藏夹。',
    '收藏夹名称支持空值校验；删除前显示确认，写入期间禁用重复操作。',
    '写操作失败时保留管理面板；成功后同步刷新收藏夹筛选与当前小说列表。',
    '删除当前筛选中的收藏夹后会自动回退到全部收藏。',
    '版本提升到 0.8.1+19，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
