abstract final class JmAppMetadata {
  static const String version = '0.8.12';
  static const String build = '30';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '标签屏蔽与原生阅读控制版';
  static const List<String> releaseNotes = [
    '新增官方标签屏蔽设置页，按等级、冷却时间和可编辑状态展示当前限制。',
    '支持开关选择需要屏蔽的标签，使用官方 JSON POST `{tags:[...]}` 保存，并在成功后刷新状态。',
    '保存失败、未登录或等级不足时保留当前选择，不伪造设置成功状态。',
    '个人中心常用服务与桌面命令面板新增标签屏蔽入口。',
    '阅读器顶部栏修复为贴边自适应高度，底部改为深色圆角面板和三个大触控阅读动作。',
    '页码、百分比与全宽进度条独立分层，手机贴底显示，桌面端自动收为居中悬浮控制条。',
    '版本提升到 0.8.12+30，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
