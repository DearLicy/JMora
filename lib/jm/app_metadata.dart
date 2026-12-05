abstract final class JmAppMetadata {
  static const String version = '0.8.9';
  static const String build = '27';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '主页面切换与 Web 图片稳定版';
  static const List<String> releaseNotes = [
    '主标签改为懒加载 PageView，只布局当前页面，避免旧页面画面盖在新页面命中区域上。',
    '首页、分类、影片、我的继续保留滚动位置、分页和已加载状态，四项底部导航与系统返回同步。',
    'Web 封面改用 Flutter 管理的 HTML 图片回退策略，消除每个封面单独注册平台视图造成的残留合成层。',
    'Web 端暂停封面 Hero 飞行动画，避免路由返回后 HTML 图片层停留在新页面之上。',
    '版本提升到 0.8.9+27，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
