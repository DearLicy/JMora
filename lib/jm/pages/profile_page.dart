import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_metadata.dart';
import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../services/jm_announcement_service.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_feature_strip.dart';
import '../widgets/jm_pressable.dart';
import 'announcements_page.dart';
import 'daily_sheet.dart';
import 'library_page.dart';
import 'login_sheet.dart';
import 'movies_page.dart';
import 'notifications_page.dart';
import 'recent_reading_page.dart';
import 'routes_sheet.dart';
import 'settings_page.dart';
import 'tasks_page.dart';

class JmProfilePage extends StatefulWidget {
  const JmProfilePage({super.key});

  @override
  State<JmProfilePage> createState() => _JmProfilePageState();
}

class _JmProfilePageState extends State<JmProfilePage>
    with AutomaticKeepAliveClientMixin {
  JmDailyData? _daily;
  int _unread = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  Future<void> _loadOverview() async {
    if (!mounted) return;
    final controller = context.read<JmAppController>();
    final preferences = context.read<JmPreferencesController>();
    final user = controller.user;
    if (user == null || !user.isLoggedIn) return;
    try {
      final daily = await controller.api.getDaily(user.uid);
      var unread = 0;
      if (preferences.unreadBadges) {
        try {
          unread = await controller.api.getUnreadNotificationCount();
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _daily = daily;
          _unread = unread;
        });
      }
    } catch (_) {}
  }

  Future<void> _login() async {
    await showJmLoginSheet(context);
    await _loadOverview();
  }

  Future<void> _logout() async {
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
    if (confirmed != true || !mounted) return;
    await context.read<JmAppController>().logout();
    if (mounted) {
      setState(() {
        _daily = null;
        _unread = 0;
      });
    }
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = context.watch<JmAppController>();
    final preferences = context.watch<JmPreferencesController>();
    final themeController = context.watch<JmThemeController>();
    final announcements = context.watch<JmAnnouncementController>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final user = controller.user;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 1000;

    final header = Row(
      children: [
        Text('我的', style: theme.textTheme.headlineMedium),
        const Spacer(),
        _HeaderAction(
          icon: Icons.notifications_none_rounded,
          badge: preferences.unreadBadges && _unread > 0 ? _unread : 0,
          label: '通知',
          onTap: () async {
            _open(const JmNotificationsPage());
            await _loadOverview();
          },
        ),
        const SizedBox(width: 7),
        _HeaderAction(
          icon: Icons.settings_outlined,
          label: '设置',
          onTap: () => _open(const JmSettingsPage()),
        ),
      ],
    );

    final identity = _UserHero(
      user: user,
      historyCount: controller.readingHistory.length,
      unread: _unread,
      unreadEnabled: preferences.unreadBadges,
      onLogin: _login,
      onSettings: () => _open(const JmSettingsPage()),
    );

    final quickActions = _QuickActionGrid(
      unread: preferences.unreadBadges ? _unread : 0,
      readingCount: controller.readingHistory.length,
      onFavorites: () =>
          _open(const JmLibraryPage(standalone: true, initialTab: 0)),
      onWatch: () =>
          _open(const JmLibraryPage(standalone: true, initialTab: 1)),
      onRecent: () => _open(const JmRecentReadingPage()),
      onNotifications: () async {
        _open(const JmNotificationsPage());
        await _loadOverview();
      },
      onTasks: () => _open(const JmTasksPage()),
      onAnnouncements: () => _open(const JmAnnouncementsPage()),
      onRoutes: () => showJmRoutesSheet(context),
      onSettings: () => _open(const JmSettingsPage()),
    );

    final dailyCard = _DailyCard(
      daily: _daily,
      loggedIn: user?.isLoggedIn == true,
      onTap: user?.isLoggedIn == true
          ? () async {
              await showJmDailySheet(context);
              await _loadOverview();
            }
          : _login,
    );

    final features = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: 'JM 全部功能', subtitle: '官方 APP 与网页版的用户功能入口'),
        const SizedBox(height: 10),
        JmFeatureStrip(desktop: desktop),
        const SizedBox(height: 10),
        _MenuRow(
          icon: Icons.movie_outlined,
          title: '影片与视频',
          subtitle: '影片筛选、详情和自定义播放器',
          onTap: () => _open(const JmMoviesPage()),
        ),
      ],
    );

    final preferencesCard = _PreferenceCard(
      themeLabel: switch (themeController.mode) {
        ThemeMode.system => '跟随系统',
        ThemeMode.light => '浅色',
        ThemeMode.dark => '深色',
      },
      routeLabel: controller.selectedRoute?.name ?? '自动选择',
      languageLabel: preferences.language == 'CN' ? '简体中文' : '繁體中文',
      announcementCount: announcements.unreadCount,
      onTap: () => _open(const JmSettingsPage()),
      onRoutes: () => showJmRoutesSheet(context),
      onAnnouncements: () => _open(const JmAnnouncementsPage()),
    );

    final account = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: '账号',
          subtitle: user?.isLoggedIn == true ? '本机已保存登录状态' : '登录后同步账号数据',
        ),
        const SizedBox(height: 10),
        _MenuRow(
          icon: user?.isLoggedIn == true
              ? Icons.logout_rounded
              : Icons.login_rounded,
          title: user?.isLoggedIn == true ? '退出当前账号' : '登录 JM 账号',
          subtitle: user?.isLoggedIn == true
              ? '${user!.username} · UID ${user.uid}'
              : '收藏、追漫、签到、评论和任务',
          danger: user?.isLoggedIn == true,
          onTap: user?.isLoggedIn == true ? _logout : _login,
        ),
      ],
    );

    final about = _AboutCard(
      onGithub: () => launchUrl(
        Uri.parse('https://github.com/DearLicy/JMora'),
        mode: LaunchMode.externalApplication,
      ),
      onDramora: () => launchUrl(
        Uri.parse('https://github.com/DearLicy/Dramora'),
        mode: LaunchMode.externalApplication,
      ),
    );

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        identity,
        const SizedBox(height: 14),
        dailyCard,
        const SizedBox(height: 22),
        const _SectionHeader(title: '我的内容', subtitle: '常用入口与账号数据'),
        const SizedBox(height: 10),
        quickActions,
        const SizedBox(height: 24),
        features,
      ],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        preferencesCard,
        const SizedBox(height: 22),
        account,
        const SizedBox(height: 22),
        about,
      ],
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: JmColors.accent,
          onRefresh: _loadOverview,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: JmContentFrame(
              maxWidth: 1180,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  desktop ? 28 : 18,
                  18,
                  desktop ? 28 : 18,
                  46,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    const SizedBox(height: 16),
                    if (desktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: left),
                          const SizedBox(width: 22),
                          Expanded(flex: 4, child: right),
                        ],
                      )
                    else ...[
                      left,
                      const SizedBox(height: 24),
                      right,
                    ],
                    const SizedBox(height: 26),
                    Center(
                      child: Text(
                        'JMora ${JmAppMetadata.versionLabel} · 无官方广告 · 内容权利归原权利人',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: muted, fontSize: 9.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: label,
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(child: Icon(icon, size: 21)),
              if (badge > 0)
                Positioned(
                  right: 7,
                  top: 6,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 15),
                    height: 15,
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: JmColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      badge > 99 ? '99+' : '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserHero extends StatelessWidget {
  const _UserHero({
    required this.user,
    required this.historyCount,
    required this.unread,
    required this.unreadEnabled,
    required this.onLogin,
    required this.onSettings,
  });

  final JmUser? user;
  final int historyCount;
  final int unread;
  final bool unreadEnabled;
  final VoidCallback onLogin;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final loggedIn = user?.isLoggedIn == true;
    final current = user;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A2227), Color(0xFF17171B), Color(0xFF241B20)],
          stops: [0, 0.56, 1],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipOval(
                child: SizedBox(
                  width: 66,
                  height: 66,
                  child: loggedIn && current!.photo.isNotEmpty
                      ? JmBrowserImage(
                          url: current.photo,
                          placeholder: const _AvatarFallback(),
                          errorPlaceholder: const _AvatarFallback(),
                        )
                      : const _AvatarFallback(),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            loggedIn
                                ? (current!.username.isEmpty
                                      ? 'JM 用户'
                                      : current.username)
                                : '登录 JM 账号',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        if (loggedIn && current!.adFree) ...[
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: JmColors.gold.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'PLUS',
                              style: TextStyle(
                                color: JmColors.gold,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      loggedIn
                          ? (current!.levelName.isEmpty
                                ? 'Lv.${current.level}'
                                : '${current.levelName} · Lv.${current.level}')
                          : '同步收藏、追漫、签到和阅读进度',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10.5,
                      ),
                    ),
                    if (loggedIn) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: (current!.expPercent / 100).clamp(0.0, 1.0),
                          minHeight: 4,
                          backgroundColor: Colors.white10,
                          color: JmColors.accentSoft,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'EXP ${current.exp} / ${current.nextLevelExp}',
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 8.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!loggedIn)
                FilledButton(
                  onPressed: onLogin,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text('登录'),
                )
              else
                IconButton(
                  onPressed: onSettings,
                  icon: const Icon(
                    Icons.tune_rounded,
                    color: Colors.white54,
                    size: 19,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.045),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Row(
              children: [
                _HeroStat(
                  value: loggedIn ? '${current!.favorites}' : '—',
                  label: '收藏',
                ),
                const _HeroDivider(),
                _HeroStat(value: '$historyCount', label: '最近阅读'),
                const _HeroDivider(),
                _HeroStat(
                  value: unreadEnabled && unread > 0 ? '$unread' : '—',
                  label: '未读',
                ),
                const _HeroDivider(),
                _HeroStat(
                  value: loggedIn ? '${current!.coin}' : '—',
                  label: 'JCoin',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(color: Colors.white38, fontSize: 9),
          ),
        ],
      ),
    );
  }
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      color: Colors.white.withValues(alpha: 0.08),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF31272D),
      child: Icon(Icons.person_rounded, color: Colors.white38, size: 32),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({
    required this.daily,
    required this.loggedIn,
    required this.onTap,
  });

  final JmDailyData? daily;
  final bool loggedIn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    JmDailyCell? today;
    for (final cell in daily?.record ?? const <JmDailyCell>[]) {
      if (cell.day == DateTime.now().day) today = cell;
    }
    final signed = today?.signed ?? false;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: signed
                      ? JmColors.mint.withValues(alpha: 0.12)
                      : JmColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  signed ? Icons.check_rounded : Icons.calendar_month_rounded,
                  color: signed ? JmColors.mint : JmColors.accent,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      !loggedIn
                          ? '登录后签到'
                          : signed
                          ? '今日签到已完成'
                          : '每日签到',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      !loggedIn
                          ? 'JCoin、EXP 与补签记录会同步到账号'
                          : daily == null
                          ? '点击查看本月记录'
                          : '补签 ${daily!.makeupUsed}/${daily!.makeupLimit} · 连续签到可领额外奖励',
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
              const Icon(
                Icons.chevron_right_rounded,
                color: JmColors.muted,
                size: 19,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionGrid extends StatelessWidget {
  const _QuickActionGrid({
    required this.unread,
    required this.readingCount,
    required this.onFavorites,
    required this.onWatch,
    required this.onRecent,
    required this.onNotifications,
    required this.onTasks,
    required this.onAnnouncements,
    required this.onRoutes,
    required this.onSettings,
  });

  final int unread;
  final int readingCount;
  final VoidCallback onFavorites;
  final VoidCallback onWatch;
  final VoidCallback onRecent;
  final VoidCallback onNotifications;
  final VoidCallback onTasks;
  final VoidCallback onAnnouncements;
  final VoidCallback onRoutes;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final actions = <_QuickActionData>[
      _QuickActionData(
        Icons.favorite_rounded,
        '收藏',
        onFavorites,
        JmColors.accent,
      ),
      _QuickActionData(
        Icons.bookmark_added_rounded,
        '追漫',
        onWatch,
        JmColors.gold,
      ),
      _QuickActionData(
        Icons.history_rounded,
        '最近阅读',
        onRecent,
        JmColors.mint,
        readingCount,
      ),
      _QuickActionData(
        Icons.notifications_active_rounded,
        '通知',
        onNotifications,
        const Color(0xFF9EB7FF),
        unread,
      ),
      _QuickActionData(
        Icons.workspace_premium_rounded,
        '任务',
        onTasks,
        const Color(0xFFD6A8FF),
      ),
      _QuickActionData(
        Icons.campaign_rounded,
        '公告',
        onAnnouncements,
        const Color(0xFFFFB347),
      ),
      _QuickActionData(
        Icons.route_rounded,
        '线路',
        onRoutes,
        const Color(0xFF7ED6C2),
      ),
      _QuickActionData(
        Icons.tune_rounded,
        '设置',
        onSettings,
        const Color(0xFFB8B8C0),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 8 : 4;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: actions.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: columns == 8 ? 1.35 : 1.05,
          ),
          itemBuilder: (context, index) => _QuickAction(data: actions[index]),
        );
      },
    );
  }
}

class _QuickActionData {
  const _QuickActionData(
    this.icon,
    this.label,
    this.onTap,
    this.color, [
    this.badge = 0,
  ]);

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final int badge;
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.data});

  final _QuickActionData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return JmPressable(
      onTap: data.onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(data.icon, color: data.color, size: 21),
                  const SizedBox(height: 6),
                  Text(
                    data.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (data.badge > 0)
              Positioned(
                right: 8,
                top: 7,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 15),
                  height: 15,
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: JmColors.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    data.badge > 99 ? '99+' : '${data.badge}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 7.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PreferenceCard extends StatelessWidget {
  const _PreferenceCard({
    required this.themeLabel,
    required this.routeLabel,
    required this.languageLabel,
    required this.announcementCount,
    required this.onTap,
    required this.onRoutes,
    required this.onAnnouncements,
  });

  final String themeLabel;
  final String routeLabel;
  final String languageLabel;
  final int announcementCount;
  final VoidCallback onTap;
  final VoidCallback onRoutes;
  final VoidCallback onAnnouncements;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: '设置与偏好', subtitle: '外观、线路、通知与阅读器'),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _MenuRow(
                icon: Icons.palette_outlined,
                title: '外观与语言',
                subtitle: '$themeLabel · $languageLabel',
                onTap: onTap,
                embedded: true,
              ),
              const _ThinDivider(),
              _MenuRow(
                icon: Icons.alt_route_rounded,
                title: '线路与图源',
                subtitle: routeLabel,
                onTap: onRoutes,
                embedded: true,
              ),
              const _ThinDivider(),
              _MenuRow(
                icon: Icons.campaign_outlined,
                title: '公告中心',
                subtitle: announcementCount > 0
                    ? '$announcementCount 条未读公告'
                    : '远程公告与项目更新',
                onTap: onAnnouncements,
                embedded: true,
              ),
              const _ThinDivider(),
              _MenuRow(
                icon: Icons.settings_outlined,
                title: '全部设置',
                subtitle: '阅读器、缓存、通知、更新与关于',
                onTap: onTap,
                embedded: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
    this.embedded = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = danger
        ? JmColors.accent
        : theme.colorScheme.onSurface.withValues(alpha: 0.82);
    final content = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.45,
                      ),
                      fontSize: 10.2,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              size: 19,
            ),
          ],
        ),
      ),
    );
    if (embedded) return content;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.onGithub, required this.onDramora});

  final VoidCallback onGithub;
  final VoidCallback onDramora;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: '关于 JMora', subtitle: '无广告漫画与影片阅读器'),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/brand/jm_logo_72.png',
                      width: 46,
                      height: 46,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'JMora',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '${JmAppMetadata.versionLabel} · ${JmAppMetadata.releaseTitle}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: muted,
                            fontSize: 9.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                '基于 Dramora 的工程与视觉约定重构。保留 JM 用户功能，移除官方广告，不绕过付费或账号权限。',
                style: TextStyle(color: muted, fontSize: 10.5, height: 1.55),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onGithub,
                      icon: const Icon(Icons.code_rounded, size: 16),
                      label: const Text('GitHub'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onDramora,
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('Dramora'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              fontSize: 9.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _ThinDivider extends StatelessWidget {
  const _ThinDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 59,
      color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
    );
  }
}
