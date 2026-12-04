abstract final class JmAppMetadata {
  static const String version = '0.7.1';
  static const String build = '9';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '交互补全与稳定性优化版';
  static const List<String> releaseNotes = [
    '详情页“更多”菜单补全复制链接、浏览器打开、官方下载和评论入口。',
    '番赏详情中的相关活动卡片现在可直接切换活动，不再是无响应占位。',
    '缓存用户会在控制器创建时恢复，登录态个人中心更早进入稳定状态。',
    '设置、通知、线路、评论、影片、阅读器和播放器统一原生按压反馈与语义标签。',
    '新增登录态个人中心、详情更多菜单和相关页面 Widget 回归测试。',
    '修复 Web 手机 viewport、底栏高度和按钮 CJK fallback 等稳定性问题。',
    '版本提升到 0.7.1+9，仍由 GitHub Actions 构建五端产物。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
