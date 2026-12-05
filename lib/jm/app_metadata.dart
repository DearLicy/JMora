abstract final class JmAppMetadata {
  static const String version = '0.8.3';
  static const String build = '21';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '主页面切换稳定版';
  static const List<String> releaseNotes = [
    '主页面改用 IndexedStack 管理选中页，彻底移除旧页面残留的合成动画层。',
    '从“我的”切换到首页、分类或影片时，画面、语义和命中测试在首帧同步切换。',
    '页面状态、滚动位置和已加载内容继续保留，不因修复切换问题重新加载。',
    '更新 320/390 手机与 1440 桌面回归测试，覆盖快速连续切换和返回历史。',
    '版本提升到 0.8.3+21，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
