abstract final class JmAppMetadata {
  static const String version = '0.6.0';
  static const String build = '7';
  static const String versionLabel = 'v$version ($build)';
  static const String releaseTitle = 'Dramora 细节还原版';
  static const List<String> releaseNotes = [
    '按压反馈改为 Dramora 式透明度叠色，移除网页式缩放和弹簧动画。',
    '首页主视觉高度、三入口快捷区、精选横滑和最近上新网格重新对齐 Dramora。',
    '主题圆角、输入框、按钮、页面转场、底栏和安全区统一到 Dramora 设计令牌。',
    '分类、影片与我的页面重新整理信息层级，减少网页式标题和重复说明。',
    '手机底栏保持四项，选中胶囊完整覆盖图标与文字。',
    '新增四项导航、首页搜索/消息入口和手机宽度布局测试。',
    'CI 增加手动触发的 unsigned iOS 预览构建，继续由 Actions 构建五端。',
  ];
  static const String githubOwner = 'DearLicy';
  static const String githubRepo = 'JMora';
  static const String githubUrl = 'https://github.com/$githubOwner/$githubRepo';
}
