abstract final class JmAppMetadata {
  static const String version = '0.8.25';
  static const String build = '43';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '个人中心观看历史版';
  static const List<String> releaseNotes = [
    '个人中心“我的内容”新增第四个“最近观看”页，游客无需登录也能查看本机视频历史。',
    '最近观看复用影片页的封面、进度、剩余时长和单条移除交互，点击卡片会进入详情并自动续播。',
    '四段内容标签在 320px 与 1.4 倍字体下仍保持紧凑、可点击且不溢出。',
    '视频历史卡片抽成共享组件，影片页和个人中心保持一致视觉和操作。',
    '新增游客个人中心、紧凑大字体、恢复与移除测试，并保持影片页历史、离线可用和播放器验证。',
    '版本提升到 0.8.25+43，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
