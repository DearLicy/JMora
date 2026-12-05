abstract final class JmAppMetadata {
  static const String version = '0.7.7';
  static const String build = '15';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '游戏库分页与内容浏览完善版';
  static const List<String> releaseNotes = [
    '游戏库新增滚动分页和“加载更多”回退入口，短列表也能继续浏览下一页。',
    '分类切换会重置页码并回到顶部，游戏条目按 ID 去重。',
    '分页失败后暂停自动请求，显示可点击重试，避免底部循环加载。',
    '新增游戏分页、分类重置、重复项、失败重试和到底状态测试。',
    '版本提升到 0.7.7+15，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
