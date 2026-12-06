abstract final class JmAppMetadata {
  static const String version = '0.8.23';
  static const String build = '41';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '影片系列连续播放版';
  static const List<String> releaseNotes = [
    '视频播放完成后，如果存在后续系列，会在重播按钮下方直接显示下一集标题和原生下一集按钮。',
    '选择下一集后播放器返回系列决策，影片详情自动替换到下一集并继续自动播放，无需返回列表重新查找。',
    '当前影片没有任何可播放地址时会显示明确提示，不再出现点击播放无响应。',
    '新增播放器结束态、下一集结果回传、系列详情替换和自动播放串联测试，并保持倍速、静音、横屏与五端布局验证通过。',
    '版本提升到 0.8.23+41，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
