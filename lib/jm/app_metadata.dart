abstract final class JmAppMetadata {
  static const String version = '0.8.4';
  static const String build = '22';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '创作者创作库与沉浸浏览版';
  static const List<String> releaseNotes = [
    '新增官方创作库：作者列表、创作作品、来源筛选和分页加载。',
    '作者主页支持头像背景、语言/来源筛选、赞助平台和相关作品。',
    '作品详情展示正文与按顺序排列的图片，并提供支持缩放和翻页的自写沉浸式浏览器。',
    '我的页“发现更多”和桌面命令面板新增创作库入口，320/390/1440 布局均已覆盖。',
    '版本提升到 0.8.4+22，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
