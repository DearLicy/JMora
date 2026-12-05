abstract final class JmAppMetadata {
  static const String version = '0.8.6';
  static const String build = '24';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '评论回复与楼中楼阅读版';
  static const List<String> releaseNotes = [
    '评论模型支持官方楼中楼 `replys` 列表，展示回复作者、时间、等级和内容。',
    '评论卡片支持展开/收起回复，并可直接选择某条主评论进行定向回复。',
    '回复发送复用官方 `comment` 接口的 `comment_id` 字段，成功后清空回复目标并刷新列表。',
    '新增嵌套回复模型、回复目标发送和回复展开 UI 回归测试。',
    '版本提升到 0.8.6+24，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
