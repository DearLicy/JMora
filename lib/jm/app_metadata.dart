abstract final class JmAppMetadata {
  static const String version = '0.8.13';
  static const String build = '31';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '原生视频播放体验版';
  static const List<String> releaseNotes = [
    '视频播放器新增缓冲进度、静音、播放结束重播、双击左右区域快退/快进 10 秒和原生反馈。',
    '修复播放中隐藏控制层后中央仍残留暂停按钮，以及整屏手势层抢占播放、静音和进度条点击的问题。',
    '视频控制栏改为手机、横屏和桌面自适应布局，44dp 触控区、集中时间显示和更清晰的缓冲/播放层级。',
    '修复 Web 自动静音后音量图标状态错误，以及手动静音在暂停和恢复播放后丢失的问题。',
    '标签屏蔽、阅读器原生控制层与全部既有功能继续保留。',
    '版本提升到 0.8.13+31，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
