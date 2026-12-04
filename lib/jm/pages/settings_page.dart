import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_metadata.dart';
import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../services/jm_update_service.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';
import 'announcements_page.dart';
import 'login_sheet.dart';
import 'routes_sheet.dart';
import 'update_sheet.dart';

class JmSettingsPage extends StatefulWidget {
  const JmSettingsPage({super.key});

  @override
  State<JmSettingsPage> createState() => _JmSettingsPageState();
}

class _JmSettingsPageState extends State<JmSettingsPage> {
  bool _checkingUpdate = false;
  String _updateMessage = '';

  Future<void> _checkUpdate() async {
    if (_checkingUpdate) return;
    setState(() {
      _checkingUpdate = true;
      _updateMessage = '';
    });
    try {
      final result = await JmUpdateService.checkLatest();
      if (mounted) await showJmUpdateSheet(context, result);
    } catch (error) {
      if (mounted) {
        setState(() => _updateMessage = error.toString());
        showJmMessage(context, error.toString(), error: true);
      }
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _clearCache() async {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    if (mounted) showJmMessage(context, '图片缓存已清理');
  }

  Future<void> _clearSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(JmPreferenceKeys.searchHistory);
    if (mounted) showJmMessage(context, '搜索历史已清空');
  }

  Future<void> _clearReadingHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空阅读历史？'),
        content: const Text('只清除本机的阅读进度，不影响收藏、追漫和账号资料。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('保留'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<JmAppController>().clearReadingHistory();
    if (mounted) showJmMessage(context, '阅读历史已清空');
  }

  Future<void> _showThemeSheet() async {
    final theme = context.read<JmThemeController>();
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 4, 8, 12),
                child: Text(
                  '选择外观',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              _ChoiceTile(
                icon: Icons.brightness_auto_rounded,
                title: '跟随系统',
                subtitle: '自动响应设备浅色与深色模式',
                selected: theme.mode == ThemeMode.system,
                onTap: () => Navigator.pop(context, ThemeMode.system),
              ),
              _ChoiceTile(
                icon: Icons.light_mode_rounded,
                title: '浅色',
                subtitle: '明亮、轻盈的日间浏览体验',
                selected: theme.mode == ThemeMode.light,
                onTap: () => Navigator.pop(context, ThemeMode.light),
              ),
              _ChoiceTile(
                icon: Icons.dark_mode_rounded,
                title: '深色',
                subtitle: '沉浸阅读，夜间更舒适',
                selected: theme.mode == ThemeMode.dark,
                onTap: () => Navigator.pop(context, ThemeMode.dark),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) await theme.setMode(selected);
  }

  Future<void> _showLanguageSheet() async {
    final prefs = context.read<JmPreferencesController>();
    final controller = context.read<JmAppController>();
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 4, 8, 12),
                child: Text(
                  '内容语言',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              _ChoiceTile(
                icon: Icons.translate_rounded,
                title: '繁體中文',
                subtitle: 'JM 官方默认内容语言',
                selected: prefs.language == 'TW',
                onTap: () => Navigator.pop(context, 'TW'),
              ),
              _ChoiceTile(
                icon: Icons.translate_rounded,
                title: '简体中文',
                subtitle: '接口支持时优先返回简体内容',
                selected: prefs.language == 'CN',
                onTap: () => Navigator.pop(context, 'CN'),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null) return;
    await prefs.setLanguage(selected);
    await controller.setLanguage(selected);
  }

  Future<void> _showReaderModeSheet() async {
    final prefs = context.read<JmPreferencesController>();
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 4, 8, 12),
                child: Text(
                  '默认阅读方式',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              _ChoiceTile(
                icon: Icons.view_agenda_rounded,
                title: '纵向滚动',
                subtitle: '连续阅读，适合长条漫画',
                selected: prefs.readerMode == 'vertical',
                onTap: () => Navigator.pop(context, 'vertical'),
              ),
              _ChoiceTile(
                icon: Icons.looks_two_rounded,
                title: '横向翻页',
                subtitle: '一页一屏，支持双指缩放',
                selected: prefs.readerMode == 'paged',
                onTap: () => Navigator.pop(context, 'paged'),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) await prefs.setReaderMode(selected);
  }

  Future<void> _showPreloadSheet() async {
    final prefs = context.read<JmPreferencesController>();
    var value = prefs.preloadLimit.toDouble();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '预加载数量',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 5),
                Text(
                  '当前 ${value.round()} 张 · 越大越顺滑，也会占用更多流量',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.48),
                    fontSize: 11,
                  ),
                ),
                Slider(
                  value: value,
                  min: 4,
                  max: 40,
                  divisions: 9,
                  onChanged: (next) => setSheetState(() => value = next),
                  onChangeEnd: (next) => prefs.setPreloadLimit(next.round()),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('完成'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _loginOrLogout() async {
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      await showJmLoginSheet(context);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('退出登录？'),
        content: const Text('本机保存的登录凭证会被移除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('退出'),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.logout();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<JmThemeController>();
    final prefs = context.watch<JmPreferencesController>();
    final controller = context.watch<JmAppController>();
    final muted = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.48);
    final user = controller.user;
    final loggedIn = user?.isLoggedIn == true;
    final accountTitle = loggedIn
        ? (user!.username.isEmpty ? '已登录' : user.username)
        : '未登录';
    final accountSubtitle = loggedIn
        ? 'UID ${user!.uid} · ${user.levelName.isEmpty ? 'Lv.${user.level}' : user.levelName}'
        : '登录后同步收藏、签到、追漫与评论区';
    return Scaffold(
      body: SafeArea(
        child: JmContentFrame(
          maxWidth: 940,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 42),
            children: [
              JmPageHeader(
                title: '设置',
                subtitle: '外观、阅读、线路与账号',
                padding: const EdgeInsets.fromLTRB(2, 4, 2, 16),
                leading: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
                ),
              ),
              _SettingsGroup(
                title: '外观与语言',
                children: [
                  _SettingsRow(
                    icon: Icons.palette_outlined,
                    title: '外观',
                    subtitle: switch (theme.mode) {
                      ThemeMode.system => '跟随系统',
                      ThemeMode.light => '浅色',
                      ThemeMode.dark => '深色',
                    },
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showThemeSheet,
                  ),
                  const _SettingsDivider(),
                  _SettingsRow(
                    icon: Icons.translate_rounded,
                    title: '内容语言',
                    subtitle: prefs.language == 'CN' ? '简体中文' : '繁體中文',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showLanguageSheet,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SettingsGroup(
                title: '浏览与线路',
                children: [
                  _SettingsRow(
                    icon: Icons.alt_route_rounded,
                    title: '线路与图源',
                    subtitle:
                        '${controller.selectedRoute?.name ?? '自动选择'} · 支持测速与自动切换',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showJmRoutesSheet(context),
                  ),
                  const _SettingsDivider(),
                  _SwitchRow(
                    icon: Icons.all_inclusive_rounded,
                    title: '无限滚动',
                    subtitle: '列表接近底部时自动加载下一页',
                    value: prefs.infiniteScroll,
                    onChanged: prefs.setInfiniteScroll,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SettingsGroup(
                title: '阅读器',
                children: [
                  _SettingsRow(
                    icon: Icons.auto_stories_rounded,
                    title: '默认阅读方式',
                    subtitle: prefs.readerMode == 'paged' ? '横向翻页' : '纵向滚动',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showReaderModeSheet,
                  ),
                  const _SettingsDivider(),
                  _SwitchRow(
                    icon: Icons.fit_screen_rounded,
                    title: '画页适应宽度',
                    subtitle: '关闭后改为适应高度，适合单页阅读',
                    value: prefs.readerFitWidth,
                    onChanged: prefs.setReaderFitWidth,
                  ),
                  const _SettingsDivider(),
                  _SwitchRow(
                    icon: Icons.touch_app_rounded,
                    title: '点击边缘翻页',
                    subtitle: '在横向阅读时点击左右区域切页',
                    value: prefs.readerTapToTurn,
                    onChanged: prefs.setReaderTapToTurn,
                  ),
                  const _SettingsDivider(),
                  _SettingsRow(
                    icon: Icons.speed_rounded,
                    title: '预加载数量',
                    subtitle: '当前 ${prefs.preloadLimit} 张画页',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showPreloadSheet,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SettingsGroup(
                title: '通知与更新',
                children: [
                  _SwitchRow(
                    icon: Icons.campaign_outlined,
                    title: '远程公告弹窗',
                    subtitle: '启动或返回应用时展示重要公告',
                    value: prefs.announcementPopup,
                    onChanged: prefs.setAnnouncementPopup,
                  ),
                  const _SettingsDivider(),
                  _SwitchRow(
                    icon: Icons.notifications_none_rounded,
                    title: '未读角标',
                    subtitle: '在“我的”页面显示站内通知数量',
                    value: prefs.unreadBadges,
                    onChanged: prefs.setUnreadBadges,
                  ),
                  const _SettingsDivider(),
                  _SwitchRow(
                    icon: Icons.system_update_alt_rounded,
                    title: '自动检查更新',
                    subtitle: '每 12 小时检查一次 GitHub Release',
                    value: prefs.autoCheckUpdate,
                    onChanged: prefs.setAutoCheckUpdate,
                  ),
                  const _SettingsDivider(),
                  _SettingsRow(
                    icon: Icons.sync_rounded,
                    title: _checkingUpdate ? '正在检查更新…' : '检查更新',
                    subtitle: _updateMessage.isEmpty
                        ? '当前版本 ${JmAppMetadata.version}'
                        : _updateMessage,
                    trailing: _checkingUpdate
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: _checkingUpdate ? null : _checkUpdate,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SettingsGroup(
                title: '缓存与数据',
                children: [
                  _SettingsRow(
                    icon: Icons.image_not_supported_outlined,
                    title: '清理图片缓存',
                    subtitle: '释放封面和画页的临时内存缓存',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _clearCache,
                  ),
                  const _SettingsDivider(),
                  _SettingsRow(
                    icon: Icons.search_off_rounded,
                    title: '清空搜索历史',
                    subtitle: '只删除本机关键词记录',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _clearSearchHistory,
                  ),
                  const _SettingsDivider(),
                  _SettingsRow(
                    icon: Icons.history_toggle_off_rounded,
                    title: '清空阅读历史',
                    subtitle: '删除本机保存的章节与页码进度',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _clearReadingHistory,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SettingsGroup(
                title: '账号',
                children: [
                  _SettingsRow(
                    icon: Icons.account_circle_outlined,
                    title: accountTitle,
                    subtitle: accountSubtitle,
                    trailing: Text(
                      user?.isLoggedIn == true ? '退出' : '登录',
                      style: const TextStyle(
                        color: JmColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: _loginOrLogout,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SettingsGroup(
                title: '关于 JMora',
                children: [
                  _SettingsRow(
                    icon: Icons.info_outline_rounded,
                    title: '版本号',
                    subtitle: JmAppMetadata.versionLabel,
                    trailing: const SizedBox.shrink(),
                  ),
                  const _SettingsDivider(),
                  _SettingsRow(
                    icon: Icons.campaign_rounded,
                    title: '公告中心',
                    subtitle: '查看远程公告与项目更新',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const JmAnnouncementsPage(),
                      ),
                    ),
                  ),
                  const _SettingsDivider(),
                  _SettingsRow(
                    icon: Icons.description_outlined,
                    title: '开源许可',
                    subtitle: '第三方组件、字体与 GPL 许可',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'JMora',
                      applicationVersion: JmAppMetadata.versionLabel,
                      applicationLegalese: 'GPL-3.0 · 基于 Dramora 视觉与工程约定',
                    ),
                  ),
                  const _SettingsDivider(),
                  _SettingsRow(
                    icon: Icons.code_rounded,
                    title: 'GitHub 项目',
                    subtitle: '源码、Release 与问题反馈',
                    trailing: const Icon(Icons.open_in_new_rounded, size: 17),
                    onTap: () => launchUrl(
                      Uri.parse('https://github.com/DearLicy/JMora'),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                  const _SettingsDivider(),
                  _SettingsRow(
                    icon: Icons.shield_outlined,
                    title: '隐私与边界',
                    subtitle: '不包含官方广告、追踪和付款绕过',
                    trailing: const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'JMora 与禁漫官方无隶属关系\n内容与接口权利归原权利人所有',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 9.5, height: 1.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.45),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Theme.of(
                context,
              ).colorScheme.outlineVariant.withValues(alpha: 0.8),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return JmPressable(
      onTap: onTap,
      semanticLabel: title,
      pressedOpacity: 0.78,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            _RowIcon(icon),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.46,
                      ),
                      fontSize: 10.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final Future<void> Function(bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    return _SettingsRow(
      icon: icon,
      title: title,
      subtitle: subtitle,
      trailing: Switch.adaptive(
        value: value,
        activeTrackColor: JmColors.accent,
        onChanged: (next) {
          HapticFeedback.selectionClick();
          onChanged(next);
        },
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 59,
      color: Theme.of(context).dividerColor.withValues(alpha: 0.55),
    );
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: Icon(
        icon,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.78),
        size: 21,
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: Icon(
        icon,
        color: selected
            ? JmColors.accent
            : theme.colorScheme.onSurface.withValues(alpha: 0.62),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.46),
          fontSize: 11,
        ),
      ),
      trailing: selected
          ? const Icon(
              Icons.check_circle_rounded,
              color: JmColors.accent,
              size: 20,
            )
          : null,
    );
  }
}
