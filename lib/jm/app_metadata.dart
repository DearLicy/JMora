abstract final class JmAppMetadata {
  static const String version = '0.8.0';
  static const String build = '18';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '小说互动与评论完善版';
  static const List<String> releaseNotes = [
    '小说详情新增点赞/取消点赞，点赞数会即时更新并与官方状态同步。',
    '小说评论支持分页加载、去重、加载更多失败暂停和手动重试。',
    '评论发送在登录后自动继续；游客会先看到登录面板，不伪造发送成功。',
    '评论面板的稳定分页与错误恢复同时适用于漫画和小说详情。',
    '版本提升到 0.8.0+18，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
