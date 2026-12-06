abstract final class JmAppMetadata {
  static const String version = '0.8.19';
  static const String build = '37';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '漫画阅读器稳帧版';
  static const List<String> releaseNotes = [
    '纵向连续阅读与横向翻页现在共享同一套模式切换逻辑，切换后保持当前画页，底部工具栏和设置面板都会持久化阅读方式与画页适配。',
    '纵向阅读改用可精确定位的列表，按真实绘制边界计算当前页，不再用整页滚动比例估算；不等高画页、短页和恢复首尾页时页码更准确。',
    '章节目录按官方 sort 排序，顶部新增上一话、下一话直达按钮，并在首尾章节禁用无效操作；切章前会保存当前进度。',
    '桌面阅读器新增方向键、PageUp/PageDown 翻页，空格显示或隐藏控制层，Esc 返回；手机底部三个主要阅读动作保持原生大触控区。',
    '新增 10 项完整漫画阅读器回归测试，覆盖越界页钳制、失败重试、模式双向同步、偏好持久化、章节边界、键盘导航和四端布局。',
    '版本提升到 0.8.19+37，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
