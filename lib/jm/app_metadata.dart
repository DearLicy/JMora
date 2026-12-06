abstract final class JmAppMetadata {
  static const String version = '0.8.17';
  static const String build = '35';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '原生专栏阅读器版';
  static const List<String> releaseNotes = [
    '专栏详情现在会调用完整 /blog?id= 接口，不再只显示列表摘要，并保留加载失败时的预览正文与手动重试入口。',
    '新增原生长文解析器，按顺序还原段落和内嵌图片；图片可进入沉浸式全屏浏览器，HTML 脚本、样式与不安全图片地址会被过滤。',
    '按专栏保存滚动比例，滚动、切后台和退出时自动保存；重新打开后恢复到上次阅读位置。',
    '新增浅色、护眼、深色主题以及字号、行距设置，长文排版立即预览并持久化。',
    '专栏列表新增分页失败暂停与手动重试，手机大字体自动改用上下堆叠卡片，桌面正文限制在舒适阅读宽度。',
    '版本提升到 0.8.17+35，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
