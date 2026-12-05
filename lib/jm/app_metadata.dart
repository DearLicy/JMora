abstract final class JmAppMetadata {
  static const String version = '0.7.9';
  static const String build = '17';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '小说收藏与阅读闭环完善版';
  static const List<String> releaseNotes = [
    '小说页新增“发现 / 小说收藏”切换，并支持自定义收藏夹筛选。',
    '小说收藏支持访客登录提示、分页去重、空状态、失败暂停和手动重试。',
    '小说详情新增收藏/取消收藏；返回小说收藏页后会自动刷新列表。',
    '补全小说详情收藏状态解析，并增加手机、桌面、游客和异常场景测试。',
    '版本提升到 0.7.9+17，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
