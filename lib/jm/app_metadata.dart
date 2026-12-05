abstract final class JmAppMetadata {
  static const String version = '0.8.7';
  static const String build = '25';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '本人评论删除与安全确认版';
  static const List<String> releaseNotes = [
    '评论模型解析 `UID`，仅对当前登录用户自己的主评论和回复显示删除入口。',
    '删除评论前显示不可撤销确认，提交官方 `comment_delete` 的评论 ID 与漫画/小说上下文。',
    '删除成功后刷新评论列表；服务端拒绝、登录失效或网络失败时保留原评论并显示错误。',
    '新增主评论删除、楼中楼回复删除、请求字段和刷新回归测试。',
    '版本提升到 0.8.7+25，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
