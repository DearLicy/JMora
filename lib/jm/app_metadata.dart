abstract final class JmAppMetadata {
  static const String version = '0.7.0';
  static const String build = '8';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '前端整体重构版';
  static const List<String> releaseNotes = [
    '全站切换为 JMora 2.0 设计系统：暖灰纸面、近黑主操作、JM 红状态色和统一圆角层级。',
    '“我的”重构为账号、我的内容、常用服务与发现三层；桌面端改为账号/服务与内容库双栏。',
    '首页升级品牌头部、组合快捷区、继续阅读、精选横滑与最近上新网格。',
    '分类、影片、搜索统一使用页面头、分段胶囊、中性面板和自适应网格。',
    '手机底栏改为悬浮四入口胶囊，桌面使用图标侧栏，Tab 切换交叉淡入不闪屏。',
    '修复底栏高度占满屏幕导致页面主体的布局问题，并新增长效回归测试。',
    '设置与通知页统一到新页面头、分组面板和深色独立 surface 层级。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
