abstract final class JmAppMetadata {
  static const String version = '0.8.24';
  static const String build = '42';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '继续观看视频版';
  static const List<String> releaseNotes = [
    '影片页新增本机“继续观看”历史，播放器会记录进度、封面、标题和类型，最多保留 30 条。',
    '影片页顶部展示继续观看横滑卡片，点击直接进入对应详情并自动继续播放，支持单条移除。',
    '观看记录在影片列表离线或加载失败时仍然可用，不会因为网络问题丢失本地恢复入口。',
    '只保留可恢复进度，已看完、片头或接近结尾的记录会自动清理。',
    '新增历史存储、播放器写入、影片页展示、离线可用与移除测试，并保持系列连续播放和播放偏好验证。',
    '版本提升到 0.8.24+42，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
