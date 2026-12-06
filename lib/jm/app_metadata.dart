abstract final class JmAppMetadata {
  static const String version = '0.8.14';
  static const String build = '32';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '原生沉浸图集浏览版';
  static const List<String> releaseNotes = [
    '创作库图片浏览器重构为可复用原生图集页面，支持自动隐藏控制层、双击缩放、屏幕/填充切换和相邻图片预热。',
    '图集控制按钮与画面手势彻底分层，修复返回、适配和桌面翻页按钮被整屏点击层抢占的问题。',
    '新增图片加载失败重试、页码与缩放状态、手机底部悬浮控件和桌面左右翻页按钮。',
    '图集在 320px 手机、横屏、桌面和 1.6 倍字体下保持可用，空图集也有明确返回路径。',
    '视频播放器、阅读器、标签屏蔽及全部既有功能继续保留。',
    '版本提升到 0.8.14+32，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
