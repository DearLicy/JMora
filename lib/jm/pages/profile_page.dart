import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_metadata.dart';
import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_feature_strip.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_refresh_indicator.dart';
import '../widgets/jm_widgets.dart';
import 'announcements_page.dart';
import 'daily_sheet.dart';
import 'detail_page.dart';
import 'login_sheet.dart';
import 'notifications_page.dart';
import 'reader_page.dart';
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
  final Map<int, List<JmComicSummary>> _cache = {};
  int _tab = 0;
  int _unread = 0;
  JmDailyData? _daily;
  bool _loadingLibrary = true;
  String? _libraryError;
  bool? _lastLoggedIn;

  @override
  bool get wantKeepAlive => true;

  Future<void> _loadAll() async {
    await Future.wait<void>([_loadOverview(), _loadLibrary(force: true)]);
  }

  Future<void> _loadOverview() async {
    if (!mounted) return;
    final controller = context.read<JmAppController>();
    final preferences = context.read<JmPreferencesController>();
    final user = controller.user;
    if (user == null || !user.isLoggedIn) {
      if (mounted) {
        setState(() {
          _daily = null;
          _unread = 0;
        });
      }
      return;
    }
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

  Future<void> _loadLibrary({bool force = false}) async {
    if (!mounted) return;
    final controller = context.read<JmAppController>();
    final user = controller.user;
    if (_tab == 2) {
      final items = _recentSummaries(controller.readingHistory);
      if (mounted) {
        setState(() {
          _cache[2] = items;
          _loadingLibrary = false;
          _libraryError = null;
        });
      }
      return;
    }
    if (user == null || !user.isLoggedIn) {
      if (mounted) {
        setState(() {
          _cache[_tab] = const [];
          _loadingLibrary = false;
          _libraryError = null;
        });
      }
      return;
    }
    if (!force && _cache.containsKey(_tab)) {
      if (mounted) {
        setState(() {
          _loadingLibrary = false;
          _libraryError = null;
        });
      }
      return;
    }
    setState(() {
      _loadingLibrary = true;
      _libraryError = null;
    });
    try {
      final result = _tab == 0
          ? await controller.api.getFavorites()
          : await controller.api.getWatchList();
      if (!mounted) return;
      setState(() {
        _cache[_tab] = result.items;
        _loadingLibrary = false;
      });
      unawaited(_warmCovers(result.items));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingLibrary = false;
        _libraryError = error.toString();
      });
    }
  }

  Future<void> _warmCovers(List<JmComicSummary> items) async {
    if (!mounted) return;
    final preferences = context.read<JmPreferencesController>();
    if (!preferences.preloadCovers) return;
    await preloadJmImages(
      context,
      items.map((item) => item.coverUrl),
      limit: preferences.preloadLimit,
    );
  }

  List<JmComicSummary> _recentSummaries(List<JmReadingPosition> history) {
    return history
        .map(
          (item) => JmComicSummary(
            id: item.albumId,
            name: item.albumTitle.isEmpty
                ? 'JM${item.albumId}'
                : item.albumTitle,
            author: item.chapterTitle,
            description: '',
            coverUrl: item.coverUrl,
            category: '',
            subCategory: '',
            updateAt: item.updatedAt ~/ 1000,
            addDate: '',
            isFavorite: false,
            liked: false,
          ),
        )
        .toList(growable: false);
  }

  Future<void> _selectTab(int tab) async {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      _loadingLibrary = true;
      _libraryError = null;
    });
    await _loadLibrary();
  }

  Future<void> _login() async {
    await showJmLoginSheet(context);
    if (!mounted) return;
    await _loadAll();
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _openDaily() async {
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      await _login();
      if (!mounted || !controller.isLoggedIn) return;
    }
    await showJmDailySheet(context);
    if (mounted) await _loadOverview();
  }

  Future<void> _openItem(JmComicSummary comic) async {
    final controller = context.read<JmAppController>();
    if (_tab == 2) {
      JmReadingPosition? position;
      for (final item in controller.readingHistory) {
        if (item.albumId == comic.id) {
          position = item;
          break;
        }
      }
      if (position != null) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => JmReaderPage(
              readId: position!.readId,
              albumId: position.albumId,
              title: position.chapterTitle.isEmpty
                  ? position.albumTitle
                  : position.chapterTitle,
              albumTitle: position.albumTitle,
              coverUrl: position.coverUrl,
              initialPage: position.page,
            ),
          ),
        );
        return;
      }
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmDetailPage(
          id: comic.id,
          summary: comic,
          heroTag: 'jm-profile-$_tab-${comic.id}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = context.watch<JmAppController>();
    final preferences = context.watch<JmPreferencesController>();
    final user = controller.user;
    final loggedIn = user?.isLoggedIn == true;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    if (_lastLoggedIn != loggedIn) {
      _lastLoggedIn = loggedIn;
      _cache.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadAll());
      });
    }

    final top = MediaQuery.paddingOf(context).top;
    final desktop = MediaQuery.sizeOf(context).width >= 900;
    final items = _cache[_tab] ?? const <JmComicSummary>[];

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: JmRefreshIndicator(
        onRefresh: _loadAll,
        child: JmContentFrame(
          maxWidth: 1180,
          child: CustomScrollView(
            key: PageStorageKey<String>(
              'jm-profile-${loggedIn ? 'in' : 'out'}',
            ),
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: _ProfileHeader(
                  top: top,
                  user: user,
                  unread: preferences.unreadBadges ? _unread : 0,
                  recentCount: controller.readingHistory.length,
                  onLogin: _login,
                  onMessages: () async {
                    _open(const JmNotificationsPage());
                    await _loadOverview();
                  },
                  onSettings: () => _open(const JmSettingsPage()),
                  onFavorites: () => _selectTab(0),
                  onRecent: () => _selectTab(2),
                ),
              ),
              if (loggedIn)
                SliverToBoxAdapter(
                  child: _QuickActions(
                    selected: _tab,
                    onFavorites: () => _selectTab(0),
                    onWatch: () => _selectTab(1),
                    onRecent: () => _selectTab(2),
                  ),
                )
              else
                const SliverToBoxAdapter(child: _GuestBenefits()),
              if (loggedIn)
                _buildLibrarySliver(
                  context,
                  items: items,
                  loading: _loadingLibrary,
                  error: _libraryError,
                ),
              if (loggedIn)
                SliverToBoxAdapter(
                  child: _DailyEntry(daily: _daily, onTap: _openDaily),
                ),
              SliverToBoxAdapter(
                child: _MoreFunctions(
                  loggedIn: loggedIn,
                  unread: preferences.unreadBadges ? _unread : 0,
                  onNotifications: () => _open(const JmNotificationsPage()),
                  onTasks: () => _open(const JmTasksPage()),
                  onAnnouncements: () => _open(const JmAnnouncementsPage()),
                  onDaily: _openDaily,
                  onRoutes: () => showJmRoutesSheet(context),
                  onSettings: () => _open(const JmSettingsPage()),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    desktop ? 18 : 14,
                    24,
                    desktop ? 18 : 14,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ProfileSectionTitle(
                        title: 'JM 全部功能',
                        subtitle: '官方 APP 与网页版的用户功能',
                      ),
                      const SizedBox(height: 10),
                      JmFeatureStrip(desktop: desktop),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 28, 16, 34),
                  child: Center(
                    child: Text(
                      'JMora ${JmAppMetadata.versionLabel} · 无官方广告 · 内容权利归原权利人',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 9.5),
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

  Widget _buildLibrarySliver(
    BuildContext context, {
    required List<JmComicSummary> items,
    required bool loading,
    required String? error,
  }) {
    if (loading && items.isEmpty) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        sliver: SliverGrid(
          delegate: SliverChildBuilderDelegate(
            (_, _) => const _ProfileSkeletonCard(),
            childCount: 6,
          ),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 140,
            crossAxisSpacing: 10,
            mainAxisSpacing: 18,
            childAspectRatio: 0.59,
          ),
        ),
      );
    }
    if (error != null && items.isEmpty) {
      return SliverToBoxAdapter(
        child: SizedBox(
          height: 280,
          child: JmErrorState(
            message: error,
            onRetry: () => _loadLibrary(force: true),
          ),
        ),
      );
    }
    if (items.isEmpty) {
      final title = switch (_tab) {
        0 => '还没有收藏',
        1 => '还没有追漫记录',
        _ => '还没有阅读记录',
      };
      final message = switch (_tab) {
        0 => '遇到喜欢的作品时，点一下心形收藏。',
        1 => '打开作品后会自动记录在这里。',
        _ => '阅读任意章节后，会保留最近进度。',
      };
      return SliverToBoxAdapter(
        child: SizedBox(
          height: 260,
          child: JmEmptyState(
            icon: switch (_tab) {
              0 => Icons.favorite_border_rounded,
              1 => Icons.bookmark_border_rounded,
              _ => Icons.history_rounded,
            },
            title: title,
            message: message,
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      sliver: SliverGrid(
        key: const ValueKey('jm-profile-library-grid'),
        delegate: SliverChildBuilderDelegate((context, index) {
          final comic = items[index];
          JmReadingPosition? position;
          if (_tab == 2) {
            for (final entry
                in context.read<JmAppController>().readingHistory) {
              if (entry.albumId == comic.id) {
                position = entry;
                break;
              }
            }
          }
          return _ProfileLibraryCard(
            key: ValueKey('jm-profile-card-$_tab-${comic.id}'),
            comic: comic,
            position: position,
            heroTag: 'jm-profile-$_tab-${comic.id}',
            onTap: () => _openItem(comic),
          );
        }, childCount: items.length),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 140,
          crossAxisSpacing: 10,
          mainAxisSpacing: 18,
          childAspectRatio: 0.59,
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.top,
    required this.user,
    required this.unread,
    required this.recentCount,
    required this.onLogin,
    required this.onMessages,
    required this.onSettings,
    required this.onFavorites,
    required this.onRecent,
  });

  final double top;
  final JmUser? user;
  final int unread;
  final int recentCount;
  final VoidCallback onLogin;
  final VoidCallback onMessages;
  final VoidCallback onSettings;
  final VoidCallback onFavorites;
  final VoidCallback onRecent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final loggedIn = user?.isLoggedIn == true;
    return Container(
      padding: EdgeInsets.fromLTRB(18, top + 5, 18, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF171719), Color(0xFF111112), Color(0xFF0B0B0C)]
              : const [Color(0xFFFFFDF9), Color(0xFFF5F2ED), Color(0xFFF7F7F8)],
          stops: const [0, 0.58, 1],
        ),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 42,
            child: Row(
              children: [
                const Spacer(),
                if (loggedIn) ...[
                  _HeaderIcon(
                    key: const ValueKey('jm-profile-messages'),
                    icon: Icons.mail_outline_rounded,
                    badge: unread,
                    onTap: onMessages,
                    semanticLabel: '消息',
                  ),
                  const SizedBox(width: 6),
                ],
                _HeaderIcon(
                  key: const ValueKey('jm-profile-settings'),
                  icon: Icons.settings_outlined,
                  onTap: onSettings,
                  semanticLabel: '设置',
                ),
              ],
            ),
          ),
          if (!loggedIn)
            _GuestProfile(onLogin: onLogin)
          else ...[
            _LoggedProfile(user: user!, onSettings: onSettings),
            const SizedBox(height: 18),
            Row(
              children: [
                _ProfileStat(
                  value: '${user!.favorites}',
                  label: '收藏',
                  onTap: onFavorites,
                ),
                _ProfileStat(
                  value: '$recentCount',
                  label: '最近阅读',
                  onTap: onRecent,
                ),
                _ProfileStat(
                  value: unread > 0 ? '$unread' : '—',
                  label: '未读',
                  onTap: onMessages,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LoggedProfile extends StatelessWidget {
  const _LoggedProfile({required this.user, required this.onSettings});

  final JmUser user;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Row(
      children: [
        JmPressable(
          onTap: onSettings,
          borderRadius: BorderRadius.circular(36),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: 0.7),
                  ),
                ),
                child: ClipOval(
                  child: user.photo.isEmpty
                      ? const _AvatarFallback()
                      : JmBrowserImage(
                          url: user.photo,
                          placeholder: const _AvatarFallback(),
                          errorPlaceholder: const _AvatarFallback(),
                        ),
                ),
              ),
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: 23,
                  height: 23,
                  decoration: BoxDecoration(
                    color: JmColors.accent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.scaffoldBackgroundColor,
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.edit_rounded,
                    color: Colors.white,
                    size: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      user.username.isEmpty ? 'JM 用户' : user.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  if (user.adFree) ...[
                    const SizedBox(width: 7),
                    const _MiniBadge(text: 'PLUS', color: JmColors.gold),
                  ],
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'ID：${user.uid}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                '${user.levelName.isEmpty ? 'Lv.${user.level}' : user.levelName}'
                ' · ${user.coin} JCoin · EXP ${user.expPercent.toStringAsFixed(0)}%',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuestProfile extends StatelessWidget {
  const _GuestProfile({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person_outline_rounded,
            color: Color(0xFF8A8A8F),
            size: 34,
          ),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '登录 JM 账号',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '同步收藏、追漫、签到和阅读进度',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ),
        JmPressable(
          key: const ValueKey('jm-profile-login'),
          onTap: onLogin,
          haptic: true,
          semanticLabel: '登录 JM 账号',
          borderRadius: BorderRadius.circular(12),
          pressedOpacity: 0.82,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              '登录',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: const Icon(
        Icons.person_outline_rounded,
        color: Color(0xFF8A8A8F),
        size: 34,
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.badge = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        JmPressable(
          semanticLabel: semanticLabel,
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          pressedOpacity: 0.76,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.72),
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.dividerColor.withValues(alpha: 0.55),
              ),
            ),
            child: Icon(icon, color: theme.colorScheme.onSurface, size: 21),
          ),
        ),
        if (badge > 0)
          Positioned(
            top: -2,
            right: -3,
            child: Container(
              constraints: const BoxConstraints(minWidth: 17),
              height: 17,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: JmColors.accent,
                shape: BoxShape.circle,
              ),
              child: Text(
                badge > 99 ? '99+' : '$badge',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label, this.onTap});

  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return JmPressable(
      onTap: onTap,
      haptic: onTap != null,
      borderRadius: BorderRadius.circular(12),
      pressedOpacity: 0.72,
      semanticLabel: label,
      child: SizedBox(
        width: 72,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.48),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.selected,
    required this.onFavorites,
    required this.onWatch,
    required this.onRecent,
  });

  final int selected;
  final VoidCallback onFavorites;
  final VoidCallback onWatch;
  final VoidCallback onRecent;

  @override
  Widget build(BuildContext context) {
    final actions = <(IconData, String, VoidCallback)>[
      (Icons.favorite_rounded, '收藏', onFavorites),
      (Icons.bookmark_added_rounded, '追漫', onWatch),
      (Icons.history_rounded, '最近阅读', onRecent),
    ];
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: List.generate(actions.length, (index) {
          final action = actions[index];
          final active = selected == index;
          return Expanded(
            child: Semantics(
              selected: active,
              child: JmPressable(
                haptic: true,
                onTap: action.$3,
                child: Column(
                  children: [
                    Icon(
                      action.$1,
                      color: active
                          ? JmColors.accent
                          : theme.colorScheme.onSurface.withValues(alpha: 0.48),
                      size: 24,
                    ),
                    const SizedBox(height: 7),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      style: TextStyle(
                        color: active
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurface.withValues(
                                alpha: 0.48,
                              ),
                        fontSize: 11.5,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      ),
                      child: Text(action.$2),
                    ),
                    const SizedBox(height: 5),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      width: active ? 14 : 0,
                      height: 3,
                      decoration: BoxDecoration(
                        color: JmColors.accent,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _GuestBenefits extends StatelessWidget {
  const _GuestBenefits();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '登录后可用',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text('跨设备同步', style: TextStyle(color: muted, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 14),
          const _BenefitRow(
            icon: Icons.devices_rounded,
            title: '多设备续读',
            detail: '换设备后从上次看到的位置继续',
          ),
          const SizedBox(height: 13),
          const _BenefitRow(
            icon: Icons.favorite_outline_rounded,
            title: '收藏与追漫同步',
            detail: '收藏夹、追漫和阅读进度跟随账号',
          ),
          const SizedBox(height: 13),
          const _BenefitRow(
            icon: Icons.notifications_none_rounded,
            title: '通知与签到同步',
            detail: '站内提醒、JCoin 与 EXP 不丢失',
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: JmColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: JmColors.accent, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.48),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileSkeletonCard extends StatelessWidget {
  const _ProfileSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(child: JmSkeletonBox(height: 999, radius: 14)),
        const SizedBox(height: 9),
        const JmSkeletonBox(height: 12, radius: 6),
        const SizedBox(height: 5),
        SizedBox(width: 72, child: const JmSkeletonBox(height: 9, radius: 5)),
      ],
    );
  }
}

class _ProfileLibraryCard extends StatelessWidget {
  const _ProfileLibraryCard({
    super.key,
    required this.comic,
    required this.onTap,
    required this.heroTag,
    this.position,
  });

  final JmComicSummary comic;
  final Object heroTag;
  final JmReadingPosition? position;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final subtitle = position != null
        ? '${position!.chapterTitle.isEmpty ? '最近阅读' : position!.chapterTitle} · 第${position!.page}页'
        : (comic.author.isEmpty ? comic.category : comic.author);
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                JmCoverImage(
                  url: comic.coverUrl,
                  title: comic.displayTitle,
                  radius: 14,
                  heroTag: heroTag,
                ),
                if (position != null)
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '第${position!.page}页',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            comic.displayTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              height: 1.3,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle.isEmpty ? 'JM${comic.id}' : subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: muted, fontSize: 10, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _DailyEntry extends StatelessWidget {
  const _DailyEntry({required this.daily, required this.onTap});

  final JmDailyData? daily;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    JmDailyCell? today;
    for (final cell in daily?.record ?? const <JmDailyCell>[]) {
      if (cell.day == DateTime.now().day) today = cell;
    }
    final signed = today?.signed ?? false;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: JmPressable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          semanticLabel: signed ? '今天已经签到' : '每日签到',
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: (signed ? JmColors.mint : JmColors.accent)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    signed ? Icons.check_rounded : Icons.calendar_month_rounded,
                    color: signed ? JmColors.mint : JmColors.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        signed ? '今天已经签到' : '每日签到',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        daily == null
                            ? '领取 JCoin、EXP 与补签记录'
                            : '本月已签 ${daily!.record.where((item) => item.signed).length} 天 · 补签 ${daily!.makeupUsed}/${daily!.makeupLimit}',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.46,
                          ),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreFunctions extends StatelessWidget {
  const _MoreFunctions({
    required this.loggedIn,
    required this.unread,
    required this.onNotifications,
    required this.onTasks,
    required this.onAnnouncements,
    required this.onDaily,
    required this.onRoutes,
    required this.onSettings,
  });

  final bool loggedIn;
  final int unread;
  final VoidCallback onNotifications;
  final VoidCallback onTasks;
  final VoidCallback onAnnouncements;
  final VoidCallback onDaily;
  final VoidCallback onRoutes;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 24, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ProfileSectionTitle(title: '更多功能', subtitle: '账号、通知与客户端设置'),
          const SizedBox(height: 10),
          Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _MoreRow(
                  icon: Icons.mail_outline_rounded,
                  title: '站内通知',
                  subtitle: unread > 0 ? '$unread 条未读通知' : '收藏更新、系统公告和站内提醒',
                  onTap: onNotifications,
                ),
                const _MoreDivider(),
                _MoreRow(
                  icon: Icons.workspace_premium_outlined,
                  title: '任务与奖励',
                  subtitle: loggedIn ? 'JCoin、EXP 与徽章任务' : '登录后查看任务',
                  onTap: onTasks,
                ),
                const _MoreDivider(),
                _MoreRow(
                  icon: Icons.campaign_outlined,
                  title: '公告中心',
                  subtitle: '远程公告、活动与项目更新',
                  onTap: onAnnouncements,
                ),
                const _MoreDivider(),
                _MoreRow(
                  icon: Icons.calendar_month_outlined,
                  title: '每日签到',
                  subtitle: loggedIn ? '签到、补签和奖励记录' : '登录后签到',
                  onTap: onDaily,
                ),
                const _MoreDivider(),
                _MoreRow(
                  icon: Icons.alt_route_rounded,
                  title: '线路与图源',
                  subtitle: '测速、自动选择和图源切换',
                  onTap: onRoutes,
                ),
                const _MoreDivider(),
                _MoreRow(
                  icon: Icons.settings_outlined,
                  title: '设置与偏好',
                  subtitle: '外观、阅读器、缓存、通知与更新',
                  onTap: onSettings,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return JmPressable(
      onTap: onTap,
      semanticLabel: title,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: Icon(
                icon,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
                size: 21,
              ),
            ),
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
            Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileSectionTitle extends StatelessWidget {
  const _ProfileSectionTitle({required this.title, required this.subtitle});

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
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.42),
              fontSize: 9.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _MoreDivider extends StatelessWidget {
  const _MoreDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 59,
      color: Theme.of(context).dividerColor.withValues(alpha: 0.55),
    );
  }
}
