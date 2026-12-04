import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../auth/jm_app_controller.dart';
import '../app_metadata.dart';
import '../models/jm_models.dart';
import '../services/jm_announcement_service.dart';
import '../services/jm_update_service.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_widgets.dart';
import 'announcements_page.dart';
import 'daily_sheet.dart';
import 'login_sheet.dart';
import 'notifications_page.dart';
import 'routes_sheet.dart';
import 'update_sheet.dart';

class JmProfilePage extends StatefulWidget {
  const JmProfilePage({super.key});

  @override
  State<JmProfilePage> createState() => _JmProfilePageState();
}

class _JmProfilePageState extends State<JmProfilePage>
    with AutomaticKeepAliveClientMixin {
  JmDailyData? _daily;
  int _unread = 0;
  bool _checkingUpdate = false;
  String _updateMessage = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  Future<void> _loadOverview() async {
    final controller = context.read<JmAppController>();
    final user = controller.user;
    if (user == null || !user.isLoggedIn) return;
    try {
      final daily = await controller.api.getDaily(user.uid);
      var unread = _unread;
      try {
        unread = await controller.api.getUnreadNotificationCount();
      } catch (_) {}
      if (mounted) {
        setState(() {
          _daily = daily;
          _unread = unread;
        });
      }
    } catch (_) {}
  }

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
      if (mounted) setState(() => _updateMessage = error.toString());
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = context.watch<JmAppController>();
    final themeController = context.watch<JmThemeController>();
    final announcements = context.watch<JmAnnouncementController>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final user = controller.user;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 44),
          children: [
            Row(
              children: [
                Text('我的', style: theme.textTheme.headlineMedium),
                const Spacer(),
                IconButton(
                  onPressed: () async {
                    await showJmRoutesSheet(context);
                    if (mounted) _loadOverview();
                  },
                  icon: const Icon(Icons.settings_ethernet_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _UserCard(
              user: user,
              onLogin: () async {
                await showJmLoginSheet(context);
                await _loadOverview();
              },
            ),
            const SizedBox(height: 14),
            _DailyCard(
              daily: _daily,
              onTap: () async {
                await showJmDailySheet(context);
                await _loadOverview();
              },
            ),
            const SizedBox(height: 22),
            Text('偏好与连接', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            _SettingTile(
              icon: Icons.dark_mode_rounded,
              title: '深色外观',
              subtitle: themeController.isDark ? '已启用 Dramora 深色视觉' : '当前为浅色外观',
              trailing: Switch.adaptive(
                value: themeController.isDark,
                onChanged: (_) => themeController.toggle(),
                activeTrackColor: JmColors.accent,
              ),
            ),
            const SizedBox(height: 9),
            _SettingTile(
              icon: Icons.alt_route_rounded,
              title: '线路与图源',
              subtitle:
                  '${controller.selectedRoute?.name ?? '未选择'} · ${jmLatency(controller.selectedRoute?.latencyMs)}',
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showJmRoutesSheet(context),
            ),
            const SizedBox(height: 9),
            _SettingTile(
              icon: Icons.image_rounded,
              title: '阅读图源',
              subtitle: controller.settings.imageSources.isEmpty
                  ? '自动跟随服务端'
                  : controller.settings.imageSources
                        .firstWhere(
                          (source) =>
                              source.key == controller.api.selectedImageSource,
                          orElse: () => controller.settings.imageSources.first,
                        )
                        .title,
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showJmRoutesSheet(context),
            ),
            if (user != null && user.isLoggedIn) ...[
              const SizedBox(height: 9),
              _SettingTile(
                icon: Icons.notifications_none_rounded,
                title: '站内通知',
                subtitle: _unread > 0 ? '$_unread 条未读通知' : '公告、收藏更新和站内提醒',
                trailing: _unread > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: JmColors.accent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '$_unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const JmNotificationsPage(),
                    ),
                  );
                  if (mounted) _loadOverview();
                },
              ),
            ],
            const SizedBox(height: 22),
            Text('公告与更新', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            _SettingTile(
              icon: Icons.campaign_outlined,
              title: '公告中心',
              subtitle: announcements.unreadCount > 0
                  ? '${announcements.unreadCount} 条未读公告'
                  : announcements.announcements.isEmpty
                  ? '查看项目公告与维护通知'
                  : '查看全部公告与历史记录',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (announcements.unreadCount > 0) ...[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: JmColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                  ],
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const JmAnnouncementsPage(),
                ),
              ),
            ),
            const SizedBox(height: 9),
            _SettingTile(
              icon: Icons.sync_rounded,
              title: _checkingUpdate ? '正在检查更新…' : '检查更新',
              subtitle: _updateMessage.isNotEmpty
                  ? _updateMessage
                  : '通过 GitHub Releases 获取最新版本',
              trailing: _checkingUpdate
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: _checkingUpdate ? null : _checkUpdate,
            ),
            const SizedBox(height: 22),
            Text('关于 JMora', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(19),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/brand/jm_logo_72.png',
                          width: 38,
                          height: 38,
                        ),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Text(
                          'JMora',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Text(
                        'v${JmAppMetadata.version}',
                        style: const TextStyle(
                          color: JmColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Text(
                    '基于 Dramora 的视觉语言重做的禁漫第三方客户端。只请求官方 API，不注入广告，不修改服务端内容。',
                    style: TextStyle(color: muted, fontSize: 12, height: 1.55),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse('https://github.com/DearLicy/Dramora'),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: const Text('查看 Dramora'),
                    style: TextButton.styleFrom(
                      foregroundColor: JmColors.accent,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),
            if (user != null && user.isLoggedIn) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('退出登录'),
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
                  if (confirmed == true && mounted) {
                    await controller.logout();
                    if (mounted) setState(() => _daily = null);
                  }
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('退出当前账号'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.onLogin});

  final JmUser? user;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final logged = user != null && user!.isLoggedIn;
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3D2428), Color(0xFF1E1B24)],
        ),
        border: Border.all(color: Colors.white10),
      ),
      child: logged
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 27,
                      backgroundColor: JmColors.accent.withValues(alpha: 0.18),
                      child: Text(
                        (user!.username.isEmpty
                                ? 'J'
                                : user!.username.characters.first)
                            .toUpperCase(),
                        style: const TextStyle(
                          color: JmColors.accentSoft,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user!.username,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user!.levelName.isEmpty
                                ? 'Lv.${user!.level}'
                                : user!.levelName,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const JmGlassChip(
                      text: '已同步',
                      icon: Icons.cloud_done_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    _UserStat(
                      label: 'JCoin',
                      value: jmCount(user!.coin),
                      accent: JmColors.gold,
                    ),
                    _UserStat(
                      label: '收藏',
                      value: '${user!.favorites}',
                      accent: JmColors.accentSoft,
                    ),
                    _UserStat(
                      label: '等级',
                      value: '${user!.level}',
                      accent: JmColors.mint,
                    ),
                  ],
                ),
                if (user!.adFree) ...[
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Icon(
                        Icons.workspace_premium_rounded,
                        color: JmColors.gold,
                        size: 15,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'JM Plus / 去广告权益已生效',
                        style: TextStyle(
                          color: JmColors.gold,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            )
          : Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: JmColors.accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    color: JmColors.accentSoft,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '登录禁漫账号',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '同步收藏、签到与阅读记录',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: onLogin,
                  style: FilledButton.styleFrom(
                    backgroundColor: JmColors.accent,
                  ),
                  child: const Text('登录'),
                ),
              ],
            ),
    );
  }
}

class _UserStat extends StatelessWidget {
  const _UserStat({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(color: Colors.white38, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.daily, required this.onTap});

  final JmDailyData? daily;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    JmDailyCell? today;
    for (final cell in daily?.record ?? const <JmDailyCell>[]) {
      if (cell.day == now.day) today = cell;
    }
    final signed = today?.signed ?? false;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                signed
                    ? Icons.check_circle_rounded
                    : Icons.calendar_today_rounded,
                color: signed ? JmColors.mint : JmColors.accent,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      signed ? '今日签到已完成' : '每日签到',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      daily == null
                          ? '点击查看本月记录'
                          : '补签 ${daily!.makeupUsed}/${daily!.makeupLimit} · 连续奖励可领取',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.45,
                        ),
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: JmColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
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
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          child: Row(
            children: [
              Icon(icon, color: JmColors.accentSoft, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.45,
                        ),
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}
