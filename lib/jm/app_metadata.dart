abstract final class JmAppMetadata {
  static const String version = '0.8.20';
  static const String build = '38';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '沉浸缩放与智能预取版';
  static const List<String> releaseNotes = [
    '横向漫画阅读新增双击 2.5 倍聚焦缩放与双指 1–4 倍缩放，缩放倍率显示在原生底部控制栏，翻页、切换模式和切换画页适配时自动复位。',
    '重构阅读器手势层，单击左右区域翻页、单击中间显示控制栏仍保持可用，缩放不再吞掉原生单指操作。',
    '临近章节末尾时自动预取下一话接口和最多 6 张画页，仅预取一次并遵循用户预加载开关；下一话打开时可更快进入阅读。',
    '新增 14 项漫画阅读器专项回归，覆盖双击、双指缩放、缩放复位、单击翻页、模式同步、章节边界、下一话预取和四端布局。',
    '版本提升到 0.8.20+38，五端产物继续由 GitHub Actions 构建。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
