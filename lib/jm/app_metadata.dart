abstract final class JmAppMetadata {
  static const String version = '0.8.2';
  static const String build = '20';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '小说发现筛选完善版';
  static const List<String> releaseNotes = [
    '小说发现页新增最新、全部、今日、本周、本月、最多浏览、章节和爱心筛选。',
    '切换筛选会重置页码、清除旧结果并回到顶部，避免不同排序的数据串页。',
    '时间筛选无结果时显示明确空状态，并引导回到“全部”或“最新”。',
    '修复请求时间戳覆盖 `t` 时间筛选的问题，漫画搜索时间筛选也同步恢复。',
    '版本提升到 0.8.2+20，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
