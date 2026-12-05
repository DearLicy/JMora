abstract final class JmAppMetadata {
  static const String version = '0.7.3';
  static const String build = '11';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '影片播放与阅读器体验修复版';
  static const List<String> releaseNotes = [
    '修复视频、写真列表被官方错误 video_type=movie 覆盖，详情现在使用当前标签类型请求。',
    'HTTP 播放地址会自动升级为 HTTPS，解决 GitHub Pages 等 HTTPS 环境的混合内容拦截。',
    'HLS.js 改为仓库内置 Web 资源，不再依赖外部 CDN；Web 播放器错误态与重试逻辑同步修正。',
    '主页面返回改为真正的标签历史，从分类或首页进入“我的”后可返回上一标签。',
    '重做漫画阅读器深色控制层，修复控制栏占满整屏高度导致返回、设置按钮点击区域错位。',
    '阅读设置改为可滚动深色面板，并补充影片类型、媒体 HTTPS、标签返回和阅读器控件测试。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
