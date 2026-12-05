abstract final class JmAppMetadata {
  static const String version = '0.8.8';
  static const String build = '26';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '任务奖励领取与确认版';
  static const List<String> releaseNotes = [
    '可领取任务卡片新增“领取奖励”，提交官方 `coin` 接口的 UID 与 task_id。',
    '领取前显示奖励确认弹窗，提交中禁用重复操作，成功后自动刷新任务状态。',
    '失败、登录失效或网络异常时保留可领取状态并显示错误，不伪造奖励。',
    '任务模型兼容官方 `done` 完成字段，新增请求字段、成功领取和失败恢复测试。',
    '版本提升到 0.8.8+26，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
