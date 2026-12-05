abstract final class JmAppMetadata {
  static const String version = '0.7.2';
  static const String build = '10';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '桌面命令面板与弱网稳定性版';
  static const List<String> releaseNotes = [
    '桌面侧栏新增“搜索与命令”入口，支持 Ctrl/⌘ + K 打开全局命令面板。',
    '新增 Ctrl/⌘ + 1–4 页面切换、Ctrl/⌘ + F 搜索以及 ? 快捷键帮助。',
    '命令面板可搜索并直达首页、分类、影片、我的、通知、设置、公告和线路图源。',
    '断网或线路失败时的长错误信息改为可滚动空状态，避免小窗口和桌面布局溢出。',
    '新增命令面板、四项快捷键、快捷键帮助和长错误状态回归测试。',
    '版本提升到 0.7.2+10，Android、iOS、Web、Windows 与 macOS 仍由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
