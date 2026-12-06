abstract final class JmAppMetadata {
  static const String version = '0.8.18';
  static const String build = '36';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '统一阅读历史版';
  static const List<String> releaseNotes = [
    '最近阅读升级为漫画、小说和专栏统一历史，首页继续阅读、个人中心最近阅读和最近阅读页使用同一份本机数据。',
    '小说与专栏阅读器会自动写入统一历史，并保存章节、滚动比例和最后阅读时间；从历史入口可直接恢复到对应内容。',
    '新增原生历史卡片，区分漫画、小说和专栏类型，显示内容封面、标题、章节/百分比、进度条和相对时间。',
    '单条删除和清空历史会同时清除对应漫画、小说或专栏的本机阅读进度；旧版漫画历史会无损迁移。',
    '游客也能查看本机最近阅读；个人中心最近阅读改为原生列表，320px 与 1.6 倍字体下不会挤压或溢出。',
    '版本提升到 0.8.18+36，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
