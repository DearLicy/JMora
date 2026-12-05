abstract final class JmAppMetadata {
  static const String version = '0.7.4';
  static const String build = '12';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '页面切换视觉冻结修复版';
  static const List<String> releaseNotes = [
    '修复“我的”切换其他主页面时视觉仍停留在旧页面、但点击已响应新页面的冻结问题。',
    'TickerMode 现在只暂停页面内部动画，不再暂停 Tab 自身的透明度和位移过渡。',
    '新增旧页面透明度从 1 正常降到 0 的回归测试，避免 UI 与点击命中区域再次分离。',
    '主页面标签历史、影片视频/写真播放和漫画阅读器修复继续保留。',
    '版本提升到 0.7.4+12，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
