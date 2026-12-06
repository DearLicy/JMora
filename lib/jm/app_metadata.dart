abstract final class JmAppMetadata {
  static const String version = '0.8.22';
  static const String build = '40';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '视频播放偏好与横屏版';
  static const List<String> releaseNotes = [
    '视频播放器会全局记住倍速与静音偏好，下一次打开任意影片时自动恢复，无需重复设置。',
    'Android 与 iOS 播放器新增横竖屏切换按钮；Web 和桌面端自动隐藏，退出播放器后恢复系统方向设置。',
    '完整版链接打开失败、地址无效或系统外部打开被拒绝时，会显示明确错误提示，不再静默无响应。',
    '新增 16 项视频播放器与偏好存储专项回归，并保持五端布局、缓冲、续播、倍速和静音测试通过。',
    '版本提升到 0.8.22+40，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
