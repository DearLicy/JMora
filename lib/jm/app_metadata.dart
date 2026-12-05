abstract final class JmAppMetadata {
  static const String version = '0.7.8';
  static const String build = '16';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '主页面切换稳定性修复版';
  static const List<String> releaseNotes = [
    '主标签切换时旧页面立即停止绘制和点击响应，不再覆盖新页面。',
    '新页面改为 190ms 轻量位移入场，页面状态和滚动位置继续保留。',
    '修复低帧率设备和 Web 平台视图下“看到我的页、点击却响应新页”的错位。',
    '新增快速连续切换、旧页不可见和滚动位置保留回归测试。',
    '版本提升到 0.7.8+16，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
