abstract final class JmAppMetadata {
  static const String version = '0.8.10';
  static const String build = '28';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '任务中心、称号与徽章版';
  static const List<String> releaseNotes = [
    '任务中心补齐官方四个分区：称号、徽章、JCoin 与 EXP，并按官方 type/filter 读取对应数据。',
    '称号支持从已解锁项目切换当前称号，徽章支持查看我的/全部并以 JCoin 购买，购买前显示价格确认。',
    'JCoin、EXP 改为官方只读进度展示，不再把任务进度误当成“领取奖励”按钮。',
    '纠正旧版对 `/coin` 的误读：该接口用于徽章购买，不是通用任务奖励领取。',
    '版本提升到 0.8.10+28，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
