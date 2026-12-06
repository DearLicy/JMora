abstract final class JmAppMetadata {
  static const String version = '0.8.16';
  static const String build = '34';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = '原生小说阅读器版';
  static const List<String> releaseNotes = [
    '小说阅读器重构为独立沉浸页面：点击正文显示或隐藏控制层，4 秒后自动隐藏，支持文本选择且不与滚动、返回按钮抢手势。',
    '新增完整目录面板，标出当前章节、NEW 与需登录/需购买章节；超长目录可滚动并自动定位当前阅读位置。',
    '按小说保存章节 ID、章节序号与滚动比例，详情页显示“继续阅读”，切后台、滚动、切换章节和退出时自动保存。',
    '新增浅色、护眼、深色三套阅读主题，以及字号、行距和段间距设置；所有偏好立即预览并持久化。',
    '正文改为按行/段落解析并增加桌面舒适阅读宽度，顶部与底部控制层使用手机悬浮条和桌面居中布局。',
    '加载失败、空章节、锁定章节和首尾章节边界均有明确状态；版本提升到 0.8.16+34。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
