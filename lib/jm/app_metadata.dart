abstract final class JmAppMetadata {
  static const String version = '0.8.11';
  static const String build = '29';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '一番赏抽取与序号结果版';
  static const List<String> releaseNotes = [
    '一番赏详情新增单抽和十连入口，使用官方 `/bonus_draw` 接口并显示 JCoin 消耗确认。',
    '抽取结果展示官方序号，支持复制序号；成功后刷新活动详情、库存和账号 JCoin。',
    '抽取请求不自动重试，避免线路失败时重复扣除 JCoin 或重复抽取。',
    '失败、余额不足、活动结束或未登录时保留当前页面并明确提示，不伪造抽取结果。',
    '版本提升到 0.8.11+29，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
