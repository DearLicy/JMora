abstract final class JmAppMetadata {
  static const String version = '0.7.5';
  static const String build = '13';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '收藏夹筛选与个人中心完善版';
  static const List<String> releaseNotes = [
    '个人中心“收藏”新增全部收藏与自定义收藏夹横向切换，并显示文件夹数量。',
    '切换收藏夹会重新加载对应内容，使用独立空状态、错误提示和重试入口。',
    '收藏夹列表读取失败时自动回退默认收藏，不影响其他个人中心功能。',
    '新增收藏夹切换、接口失败降级、单文件夹读取失败和桌面自适应回归测试。',
    '版本提升到 0.7.5+13，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
