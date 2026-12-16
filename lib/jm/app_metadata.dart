abstract final class JmAppMetadata {
  static const String version = '0.8.27';
  static const String build = '45';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '命令面板易用性更新';
  static const List<String> releaseNotes = [
    '支持多词搜索、一键清除和显式关闭。',
    '键盘导航自动显示选中项；移动端搜索避开软键盘。',
    '保留输入法组合输入，并遵循系统减少动效设置。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
