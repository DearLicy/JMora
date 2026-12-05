abstract final class JmAppMetadata {
  static const String version = '0.8.5';
  static const String build = '23';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '漫画收藏夹管理与归档版';
  static const List<String> releaseNotes = [
    '漫画收藏夹支持新建、重命名和删除，空收藏夹也能直接进入管理。',
    '已收藏漫画可在详情页移动到自定义收藏夹，移动失败保留官方提示。',
    '收藏夹操作成功后刷新个人中心列表和当前收藏页，删除当前筛选夹自动回到全部收藏。',
    '新增 `/favorite_folder` 请求字段测试、收藏夹管理成功路径和详情页移动回归。',
    '版本提升到 0.8.5+23，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
