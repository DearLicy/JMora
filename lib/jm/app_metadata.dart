abstract final class JmAppMetadata {
  static const String version = '0.8.21';
  static const String build = '39';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '纵向沉浸缩放版';
  static const List<String> releaseNotes = [
    '纵向漫画阅读默认支持双击画页进入沉浸查看层，在独立黑色画布中双击 2.5 倍聚焦缩放或双指 1–4 倍缩放。',
    '沉浸查看层显示当前页数、总页数和实时缩放倍率，关闭按钮、Esc 与系统返回都会优先退出查看层，不会误退出整个阅读器。',
    '查看层沿用当前章节画页切片和预加载机制，退出后恢复阅读控制栏与当前纵向阅读位置。',
    '新增 16 项漫画阅读器专项回归，覆盖横向缩放、纵向沉浸查看、返回分层、模式同步、章节预取、键盘和四端布局。',
    '版本提升到 0.8.21+39，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
