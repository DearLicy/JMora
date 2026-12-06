import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_metadata.dart';
import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart' show JmFavoriteFolder;
import '../models/jm_movie_models.dart' show JmMovieSummary;
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../services/jm_video_history_store.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_comic_folder_manager.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_reading_history_tile.dart';
import '../widgets/jm_refresh_indicator.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_video_history_card.dart';
import '../widgets/jm_widgets.dart';
import 'announcements_page.dart';
import 'blog_pages.dart';
import 'bonus_page.dart';
import 'community_pages.dart';
import 'creator_pages.dart';
import 'daily_sheet.dart';
import 'detail_page.dart';
import 'games_page.dart';
import 'login_sheet.dart';
import 'movie_detail_page.dart';
import 'notifications_page.dart';
import 'novel_pages.dart';
import 'reading_history_resume.dart';
import 'routes_sheet.dart';
import 'settings_page.dart';
import 'tasks_page.dart';
import 'tag_block_page.dart';
import 'weekly_page.dart';

class JmProfilePage extends StatefulWidget {
  const JmProfilePage({
    super.key,
    this.videoHistoryStore = const JmVideoHistoryStore(),
  });

  final JmVideoHistoryStore videoHistoryStore;

  @override
  State<JmProfilePage> createState() => _JmProfilePageState();
}

class _JmProfilePageState extends State<JmProfilePage>
    with AutomaticKeepAliveClientMixin {
  final Map<int, List<JmComicSummary>> _cache = {};
  final Map<int, int> _libraryPage = {};
  final Map<int, bool> _libraryHasMore = {};
  final _profileScroll = ScrollController();
  int _tab = 0;
  List<JmFavoriteFolder> _favoriteFolders = const [];
  String _favoriteFolderId = '0';
  int _libraryEpoch = 0;
  int _unread = 0;
  JmDailyData? _daily;
  List<JmVideoHistoryEntry> _videoHistory = const [];
  bool _loadingLibrary = true;
  bool _loadingMoreLibrary = false;
  String? _loadMoreLibraryError;
  String? _libraryError;
  bool? _lastLoggedIn;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _profileScroll.addListener(_handleProfileScroll);
  }

  @override
  void dispose() {
    _profileScroll
      ..removeListener(_handleProfileScroll)
      ..dispose();
    super.dispose();
  }

  void _handleProfileScroll() {
    if (_tab >= 2 ||
        !_profileScroll.hasClients ||
        _profileScroll.position.extentAfter > 520) {
      return;
    }
    unawaited(_loadMoreLibrary());
  }

  Future<void> _loadAll() async {
    await Future.wait<void>([
      _loadOverview(),
      _loadVideoHistory(),
      () async {
        await _loadFavoriteFolders();
        if (mounted) await _loadLibrary(force: true);
      }(),
    ]);
  }

  Future<void> _loadVideoHistory() async {
    final history = await widget.videoHistoryStore.readAll();
    if (!mounted) return;
    setState(() => _videoHistory = history);
  }

  Future<void> _loadFavoriteFolders() async {
    if (!mounted) return;
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      if (!mounted) return;
      setState(() {
        _favoriteFolders = const [];
        _favoriteFolderId = '0';
      });
      return;
    }
    try {
      final folders = await controller.api.getFavoriteFolders();
      if (!mounted) return;
      setState(() {
        _favoriteFolders = folders;
        if (_favoriteFolderId != '0' &&
            !folders.any((folder) => folder.id == _favoriteFolderId)) {
          _favoriteFolderId = '0';
          _cache.remove(0);
        }
      });
    } catch (_) {
      // 收藏夹读取失败不阻塞默认收藏列表。
    }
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
      if (!mounted) return;
      setState(() {
        _daily = daily;
        _unread = unread;
      });
    } catch (_) {
      // 概览失败不影响收藏、追漫和本地历史。
    }
  }

  Future<void> _loadLibrary({bool force = false}) async {
    if (!mounted) return;
    final epoch = ++_libraryEpoch;
    final controller = context.read<JmAppController>();
    final user = controller.user;
    if (_tab == 2 || _tab == 3) {
      final items = _tab == 2
          ? _recentSummaries(controller.readingHistory)
          : const <JmComicSummary>[];
      if (!mounted) return;
      setState(() {
        _cache[_tab] = items;
        _loadingLibrary = false;
        _loadingMoreLibrary = false;
        _loadMoreLibraryError = null;
        _libraryHasMore[_tab] = false;
        _libraryError = null;
      });
      return;
    }
    if (user == null || !user.isLoggedIn) {
      if (!mounted) return;
      setState(() {
        _cache[_tab] = const [];
        _loadingLibrary = false;
        _loadingMoreLibrary = false;
        _loadMoreLibraryError = null;
        _libraryHasMore[_tab] = false;
        _libraryError = null;
      });
      return;
    }
    if (!force && _cache.containsKey(_tab)) {
      if (!mounted) return;
      setState(() {
        _loadingLibrary = false;
        _loadingMoreLibrary = false;
        _loadMoreLibraryError = null;
        _libraryError = null;
      });
      return;
    }
    setState(() {
      _loadingLibrary = true;
      _loadingMoreLibrary = false;
      _loadMoreLibraryError = null;
      _libraryError = null;
    });
    try {
      final result = _tab == 0
          ? await controller.api.getFavorites(folderId: _favoriteFolderId)
          : await controller.api.getWatchList();
      if (!mounted || epoch != _libraryEpoch) return;
      setState(() {
        _cache[_tab] = result.items;
        _libraryPage[_tab] = result.page > 0 ? result.page : 1;
        _libraryHasMore[_tab] =
            result.items.isNotEmpty &&
            (result.total <= 0 || result.items.length < result.total);
        _loadingLibrary = false;
      });
      unawaited(_warmCovers(result.items));
    } catch (error) {
      if (!mounted || epoch != _libraryEpoch) return;
      setState(() {
        _loadingLibrary = false;
        _libraryError = error.toString();
      });
    }
  }

  Future<void> _loadMoreLibrary({bool manual = false}) async {
    final tab = _tab;
    if (!mounted ||
        tab >= 2 ||
        _loadingLibrary ||
        _loadingMoreLibrary ||
        (!manual && _loadMoreLibraryError != null) ||
        _libraryHasMore[tab] != true) {
      return;
    }
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) return;
    final folderId = _favoriteFolderId;
    final epoch = _libraryEpoch;
    final page = (_libraryPage[tab] ?? 1) + 1;
    final current = _cache[tab] ?? const <JmComicSummary>[];
    setState(() {
      _loadingMoreLibrary = true;
      _loadMoreLibraryError = null;
    });
    try {
      final result = tab == 0
          ? await controller.api.getFavorites(page: page, folderId: folderId)
          : await controller.api.getWatchList(page: page);
      if (!mounted ||
          epoch != _libraryEpoch ||
          tab != _tab ||
          (tab == 0 && folderId != _favoriteFolderId)) {
        return;
      }
      final seen = current.map((item) => item.id).toSet();
      final appended = result.items
          .where((item) => item.id.isNotEmpty && seen.add(item.id))
          .toList(growable: false);
      final combined = [...current, ...appended];
      final hasMore =
          result.items.isNotEmpty &&
          appended.isNotEmpty &&
          (result.total <= 0 || combined.length < result.total);
      setState(() {
        _cache[tab] = combined;
        _libraryPage[tab] = result.page > 0 ? result.page : page;
        _libraryHasMore[tab] = hasMore;
        _loadingMoreLibrary = false;
      });
      unawaited(_warmCovers(appended));
    } catch (error) {
      if (!mounted || epoch != _libraryEpoch || tab != _tab) return;
      setState(() {
        _loadingMoreLibrary = false;
        _loadMoreLibraryError = error.toString();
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
      _loadingMoreLibrary = false;
      _loadMoreLibraryError = null;
      _libraryError = null;
    });
    await _loadLibrary();
  }

  Future<void> _selectFavoriteFolder(String folderId) async {
    if (_favoriteFolderId == folderId) return;
    setState(() {
      _favoriteFolderId = folderId;
      _cache.remove(0);
      _libraryPage.remove(0);
      _libraryHasMore.remove(0);
      _loadingLibrary = true;
      _loadingMoreLibrary = false;
      _loadMoreLibraryError = null;
      _libraryError = null;
    });
    await _loadLibrary(force: true);
  }

  Future<void> _manageFavoriteFolders() async {
    var changed = false;
    await showJmComicFolderManager(
      context,
      folders: _favoriteFolders,
      onChanged: () {
        changed = true;
      },
    );
    if (!mounted || !changed) return;
    await _loadFavoriteFolders();
    if (mounted) await _loadLibrary(force: true);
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

  Future<void> _openReadingEntry(JmReadingPosition item) =>
      openJmReadingHistoryEntry(context, item);

  Future<void> _removeReadingEntry(JmReadingPosition item) =>
      context.read<JmAppController>().removeReadingEntry(item);

  Future<void> _openVideoHistory(JmVideoHistoryEntry entry) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmMovieDetailPage(
          id: entry.contentId,
          videoType: entry.videoType,
          summary: JmMovieSummary(
            id: entry.contentId,
            title: entry.title,
            photo: entry.poster,
            date: '',
            views: 0,
            videoType: entry.videoType,
            duration: jmDurationLabel(entry.duration.inSeconds),
            description: '',
          ),
          autoPlay: true,
        ),
      ),
    );
    if (mounted) await _loadVideoHistory();
  }

  Future<void> _removeVideoHistory(JmVideoHistoryEntry entry) async {
    await widget.videoHistoryStore.remove(entry.contentId);
    await _loadVideoHistory();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = context.watch<JmAppController>();
    final preferences = context.watch<JmPreferencesController>();
    final user = controller.user;
    final loggedIn = user?.isLoggedIn == true;
    if (_lastLoggedIn != loggedIn) {
      _lastLoggedIn = loggedIn;
      _cache.clear();
      _libraryPage.clear();
      _libraryHasMore.clear();
      _libraryEpoch++;
      _favoriteFolders = const [];
      _favoriteFolderId = '0';
      _loadingMoreLibrary = false;
      _loadMoreLibraryError = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadAll());
      });
    }

    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 980;
    final items = _cache[_tab] ?? const <JmComicSummary>[];
    final horizontal = desktop ? 28.0 : 16.0;
    final recentCount = controller.readingHistory.length;

    final account = _AccountCard(
      user: loggedIn ? user : null,
      daily: _daily,
      recentCount: recentCount,
      unread: preferences.unreadBadges ? _unread : 0,
      onLogin: _login,
      onSettings: () => _open(const JmSettingsPage()),
      onFavorites: () => _selectTab(0),
      onRecent: () => _selectTab(2),
      onMessages: () => _open(const JmNotificationsPage()),
    );
    final library = _LibrarySection(
      loggedIn: loggedIn,
      selectedTab: _tab,
      favoriteFolders: _favoriteFolders,
      selectedFolderId: _favoriteFolderId,
      items: items,
      loading: _loadingLibrary,
      loadingMore: _loadingMoreLibrary,
      loadMoreError: _loadMoreLibraryError,
      hasMore: _libraryHasMore[_tab] ?? false,
      error: _libraryError,
      readingHistory: controller.readingHistory,
      videoHistory: _videoHistory,
      onSelectTab: _selectTab,
      onSelectFolder: _selectFavoriteFolder,
      onManageFolders: _manageFavoriteFolders,
      onLoadMore: () => unawaited(_loadMoreLibrary(manual: true)),
      onRetry: () => _loadLibrary(force: true),
      onOpen: _openItem,
      onOpenHistory: _openReadingEntry,
      onRemoveHistory: _removeReadingEntry,
      onOpenVideoHistory: _openVideoHistory,
      onRemoveVideoHistory: _removeVideoHistory,
    );
    final services = _ServicesSection(
      loggedIn: loggedIn,
      daily: _daily,
      unread: preferences.unreadBadges ? _unread : 0,
      onDaily: _openDaily,
      onTasks: () => _open(const JmTasksPage()),
      onNotifications: () => _open(const JmNotificationsPage()),
      onAnnouncements: () => _open(const JmAnnouncementsPage()),
      onTagBlock: () => _open(const JmTagBlockPage()),
    );
    final explore = _ExploreSection(
      onWeekly: () => _open(const JmWeeklyPage()),
      onBlogs: () => _open(const JmBlogsPage()),
      onCommunity: () => _open(const JmForumPage()),
      onGames: () => _open(const JmGamesPage()),
      onNovels: () => _open(const JmNovelsPage()),
      onCreators: () => _open(const JmCreatorsPage()),
      onBonus: () => _open(const JmBonusPage()),
      onRoutes: () => showJmRoutesSheet(context),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: JmRefreshIndicator(
          onRefresh: _loadAll,
          child: ListView(
            controller: _profileScroll,
            key: PageStorageKey<String>('jm-profile-scroll-v2-$loggedIn'),
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              JmContentFrame(
                maxWidth: 1180,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    JmPageHeader(
                      title: '我的',
                      subtitle: loggedIn ? '账号、内容库与阅读服务' : '登录后同步收藏和阅读进度',
                      padding: EdgeInsets.fromLTRB(
                        horizontal,
                        12,
                        horizontal,
                        8,
                      ),
                      actions: [
                        if (loggedIn)
                          JmRoundIconButton(
                            key: const ValueKey('jm-profile-messages'),
                            icon: Icons.notifications_none_rounded,
                            badge: preferences.unreadBadges ? _unread : 0,
                            semanticLabel: '站内通知',
                            onTap: () {
                              _open(const JmNotificationsPage());
                              unawaited(_loadOverview());
                            },
                          ),
                        if (loggedIn) const SizedBox(width: 8),
                        JmRoundIconButton(
                          key: const ValueKey('jm-profile-settings'),
                          icon: Icons.settings_outlined,
                          semanticLabel: '设置',
                          onTap: () => _open(const JmSettingsPage()),
                        ),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontal,
                        4,
                        horizontal,
                        0,
                      ),
                      child: desktop
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 360,
                                  child: Column(
                                    children: [
                                      account,
                                      const SizedBox(height: 24),
                                      services,
                                      const SizedBox(height: 24),
                                      explore,
                                      const SizedBox(height: 20),
                                      const _ProfileFooter(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  child: Column(
                                    children: [
                                      library,
                                      const SizedBox(height: 20),
                                      const _ReadingTip(),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                account,
                                const SizedBox(height: 24),
                                library,
                                const SizedBox(height: 24),
                                services,
                                const SizedBox(height: 24),
                                explore,
                                const SizedBox(height: 20),
                                const _ProfileFooter(),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.user,
    required this.daily,
    required this.recentCount,
    required this.unread,
    required this.onLogin,
    required this.onSettings,
    required this.onFavorites,
    required this.onRecent,
    required this.onMessages,
  });

  final JmUser? user;
  final JmDailyData? daily;
  final int recentCount;
  final int unread;
  final VoidCallback onLogin;
  final VoidCallback onSettings;
  final VoidCallback onFavorites;
  final VoidCallback onRecent;
  final VoidCallback onMessages;

  bool get _signedToday {
    final value = daily;
    if (value == null) return false;
    final today = DateTime.now().day;
    return value.record.any((cell) => cell.day == today && cell.signed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = user;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: context.jmLine),
        boxShadow: theme.brightness == Brightness.light
            ? const [
                BoxShadow(
                  color: Color(0x0F000000),
                  blurRadius: 32,
                  offset: Offset(0, 12),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -58,
            top: -64,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    JmColors.accent.withValues(alpha: 0.14),
                    JmColors.accent.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Column(
            children: [
              if (current == null)
                _GuestAccount(onLogin: onLogin)
              else
                _LoggedAccount(
                  user: current,
                  signedToday: _signedToday,
                  onSettings: onSettings,
                ),
              const SizedBox(height: 20),
              Divider(height: 1, color: context.jmLine),
              const SizedBox(height: 12),
              if (current == null)
                const _GuestMetrics()
              else
                Row(
                  children: [
                    Expanded(
                      child: JmMetric(
                        value: jmCount(current.favorites),
                        label: '收藏',
                        onTap: onFavorites,
                      ),
                    ),
                    SizedBox(
                      height: 38,
                      child: VerticalDivider(color: context.jmLine),
                    ),
                    Expanded(
                      child: JmMetric(
                        value: jmCount(recentCount),
                        label: '最近阅读',
                        onTap: onRecent,
                      ),
                    ),
                    SizedBox(
                      height: 38,
                      child: VerticalDivider(color: context.jmLine),
                    ),
                    Expanded(
                      child: JmMetric(
                        value: unread > 0 ? jmCount(unread) : '—',
                        label: '未读',
                        onTap: onMessages,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LoggedAccount extends StatelessWidget {
  const _LoggedAccount({
    required this.user,
    required this.signedToday,
    required this.onSettings,
  });

  final JmUser user;
  final bool signedToday;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final level = user.levelName.isEmpty ? 'Lv.${user.level}' : user.levelName;
    return Row(
      children: [
        JmPressable(
          key: const ValueKey('jm-profile-avatar'),
          onTap: onSettings,
          borderRadius: BorderRadius.circular(40),
          semanticLabel: '账号设置',
          pressedOpacity: 0.8,
          child: _Avatar(url: user.photo, name: user.username, size: 76),
        ),
        const SizedBox(width: 16),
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
                        fontSize: 23,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.55,
                      ),
                    ),
                  ),
                  if (user.adFree) ...[
                    const SizedBox(width: 7),
                    const _Pill(label: 'PLUS', accent: true),
                  ],
                ],
              ),
              const SizedBox(height: 7),
              Text(
                'UID ${user.uid}',
                style: TextStyle(color: context.jmMuted, fontSize: 11),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 6,
                children: [
                  _Pill(label: level),
                  _Pill(label: '${jmCount(user.coin)} JCoin'),
                  if (signedToday) const _Pill(label: '今日已签', accent: true),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuestAccount extends StatelessWidget {
  const _GuestAccount({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Avatar(url: '', name: 'JM', size: 76),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '登录 JM 账号',
                style: TextStyle(
                  fontSize: 23,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '同步收藏、追漫、签到和阅读进度',
                style: TextStyle(
                  color: context.jmMuted,
                  fontSize: 11.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('jm-profile-login'),
                  onPressed: onLogin,
                  child: const Text('登录账号'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuestMetrics extends StatelessWidget {
  const _GuestMetrics();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _GuestMetric(
            icon: Icons.favorite_border_rounded,
            title: '收藏同步',
          ),
        ),
        SizedBox(height: 38, child: VerticalDivider(color: context.jmLine)),
        Expanded(
          child: _GuestMetric(
            icon: Icons.bookmark_border_rounded,
            title: '追漫同步',
          ),
        ),
        SizedBox(height: 38, child: VerticalDivider(color: context.jmLine)),
        Expanded(
          child: _GuestMetric(icon: Icons.history_rounded, title: '进度同步'),
        ),
      ],
    );
  }
}

class _GuestMetric extends StatelessWidget {
  const _GuestMetric({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Icon(icon, size: 19, color: context.jmMuted),
          const SizedBox(height: 5),
          Text(title, style: TextStyle(color: context.jmMuted, fontSize: 10)),
        ],
      ),
    );
  }
}

class _LibrarySection extends StatelessWidget {
  const _LibrarySection({
    required this.loggedIn,
    required this.selectedTab,
    required this.favoriteFolders,
    required this.selectedFolderId,
    required this.items,
    required this.loading,
    required this.loadingMore,
    required this.loadMoreError,
    required this.hasMore,
    required this.error,
    required this.readingHistory,
    required this.videoHistory,
    required this.onSelectTab,
    required this.onSelectFolder,
    required this.onManageFolders,
    required this.onLoadMore,
    required this.onRetry,
    required this.onOpen,
    required this.onOpenHistory,
    required this.onRemoveHistory,
    required this.onOpenVideoHistory,
    required this.onRemoveVideoHistory,
  });

  final bool loggedIn;
  final int selectedTab;
  final List<JmFavoriteFolder> favoriteFolders;
  final String selectedFolderId;
  final List<JmComicSummary> items;
  final bool loading;
  final bool loadingMore;
  final String? loadMoreError;
  final bool hasMore;
  final String? error;
  final List<JmReadingPosition> readingHistory;
  final List<JmVideoHistoryEntry> videoHistory;
  final ValueChanged<int> onSelectTab;
  final ValueChanged<String> onSelectFolder;
  final VoidCallback onManageFolders;
  final VoidCallback onLoadMore;
  final VoidCallback onRetry;
  final ValueChanged<JmComicSummary> onOpen;
  final ValueChanged<JmReadingPosition> onOpenHistory;
  final ValueChanged<JmReadingPosition> onRemoveHistory;
  final ValueChanged<JmVideoHistoryEntry> onOpenVideoHistory;
  final ValueChanged<JmVideoHistoryEntry> onRemoveVideoHistory;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JmSectionHeading(title: '我的内容', subtitle: '收藏、追漫、阅读与观看'),
        const SizedBox(height: 12),
        JmSegmentedControl<int>(
          selected: selectedTab,
          onChanged: onSelectTab,
          compact: true,
          segments: const [
            JmSegment(value: 0, label: '收藏'),
            JmSegment(value: 1, label: '追漫'),
            JmSegment(value: 2, label: '最近阅读'),
            JmSegment(value: 3, label: '最近观看'),
          ],
        ),
        if (loggedIn && selectedTab == 0) ...[
          const SizedBox(height: 12),
          _FavoriteFolderStrip(
            folders: favoriteFolders,
            selectedFolderId: selectedFolderId,
            onSelected: onSelectFolder,
            onManage: onManageFolders,
          ),
        ],
        const SizedBox(height: 14),
        if (selectedTab == 2)
          _historySection(context)
        else if (selectedTab == 3)
          _videoHistorySection(context)
        else if (!loggedIn)
          JmPanel(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: context.jmSurfaceMuted,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    color: context.jmMuted,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '登录后显示你的漫画库',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                Text(
                  '收藏、追漫和跨设备阅读进度都会出现在这里。',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.jmMuted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          )
        else if (loading && items.isEmpty)
          const _LibrarySkeleton()
        else if (error != null && items.isEmpty)
          JmPanel(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
            child: Column(
              children: [
                Icon(Icons.cloud_off_rounded, color: context.jmMuted),
                const SizedBox(height: 10),
                const Text('内容没有加载出来'),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: onRetry, child: const Text('重新加载')),
              ],
            ),
          )
        else if (items.isEmpty)
          JmPanel(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
            child: Column(
              children: [
                Icon(
                  selectedTab == 0
                      ? Icons.favorite_border_rounded
                      : selectedTab == 1
                      ? Icons.bookmark_border_rounded
                      : Icons.history_rounded,
                  color: context.jmMuted,
                  size: 28,
                ),
                const SizedBox(height: 10),
                Text(
                  selectedTab == 0
                      ? '还没有收藏漫画'
                      : selectedTab == 1
                      ? '还没有追漫记录'
                      : '还没有阅读记录',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900
                  ? 4
                  : constraints.maxWidth >= 560
                  ? 3
                  : 2;
              return GridView.builder(
                key: const ValueKey('jm-profile-library-grid'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 18,
                  childAspectRatio: 0.62,
                ),
                itemBuilder: (context, index) {
                  final comic = items[index];
                  return _LibraryCard(
                    key: ValueKey('jm-profile-card-$selectedTab-${comic.id}'),
                    comic: comic,
                    position: null,
                    heroTag: 'jm-profile-$selectedTab-${comic.id}',
                    onTap: () => onOpen(comic),
                  );
                },
              );
            },
          ),
        if (loggedIn && selectedTab != 2 && items.isNotEmpty) ...[
          const SizedBox(height: 14),
          _LibraryPaginationFooter(
            loading: loadingMore,
            error: loadMoreError,
            hasMore: hasMore,
            onLoadMore: onLoadMore,
          ),
        ],
      ],
    );
  }

  Widget _historySection(BuildContext context) {
    if (readingHistory.isEmpty) {
      return JmPanel(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
        child: Column(
          children: [
            Icon(Icons.history_rounded, color: context.jmMuted, size: 28),
            const SizedBox(height: 10),
            const Text(
              '还没有阅读记录',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              '打开漫画、小说或专栏后，会在这里保留最近阅读位置。',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.jmMuted, fontSize: 10.5),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        for (var index = 0; index < readingHistory.length; index++) ...[
          if (index > 0) const SizedBox(height: 10),
          JmReadingHistoryTile(
            key: ValueKey(
              'jm-profile-history-${readingHistory[index].contentKey}',
            ),
            item: readingHistory[index],
            onTap: () => onOpenHistory(readingHistory[index]),
            onRemove: () => onRemoveHistory(readingHistory[index]),
          ),
        ],
      ],
    );
  }

  Widget _videoHistorySection(BuildContext context) {
    if (videoHistory.isEmpty) {
      return JmPanel(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
        child: Column(
          children: [
            Icon(
              Icons.video_library_outlined,
              color: context.jmMuted,
              size: 28,
            ),
            const SizedBox(height: 10),
            const Text(
              '还没有观看记录',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              '打开电影、视频或写真后，会在这里保留可继续观看的位置。',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.jmMuted, fontSize: 10.5),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: videoHistory.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final entry = videoHistory[index];
          return JmVideoHistoryCard(
            entry: entry,
            onTap: () => onOpenVideoHistory(entry),
            onRemove: () => onRemoveVideoHistory(entry),
          );
        },
      ),
    );
  }
}

class _LibraryPaginationFooter extends StatelessWidget {
  const _LibraryPaginationFooter({
    required this.loading,
    required this.error,
    required this.hasMore,
    required this.onLoadMore,
  });

  final bool loading;
  final String? error;
  final bool hasMore;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('正在加载更多', style: TextStyle(fontSize: 10.5)),
          ],
        ),
      );
    }
    if (error != null) {
      return Center(
        child: TextButton.icon(
          onPressed: onLoadMore,
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: const Text('加载失败，点此重试'),
        ),
      );
    }
    if (hasMore) {
      return Center(
        child: TextButton(onPressed: onLoadMore, child: const Text('加载更多')),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        '已经到底了',
        textAlign: TextAlign.center,
        style: TextStyle(color: context.jmSubtle, fontSize: 10),
      ),
    );
  }
}

class _FavoriteFolderStrip extends StatelessWidget {
  const _FavoriteFolderStrip({
    required this.folders,
    required this.selectedFolderId,
    required this.onSelected,
    required this.onManage,
  });

  final List<JmFavoriteFolder> folders;
  final String selectedFolderId;
  final ValueChanged<String> onSelected;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final entries = <({String id, String name, int count})>[
      (id: '0', name: '全部收藏', count: 0),
      for (final folder in folders)
        (id: folder.id, name: folder.name, count: folder.count),
    ];
    return SizedBox(
      height: 38,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final entry = entries[index];
                final selected = entry.id == selectedFolderId;
                return JmPressable(
                  key: ValueKey('jm-favorite-folder-${entry.id}'),
                  onTap: () => onSelected(entry.id),
                  borderRadius: BorderRadius.circular(12),
                  semanticLabel: entry.name,
                  pressedOpacity: 0.76,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? Theme.of(context).colorScheme.onSurface
                          : context.jmSurfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          selected
                              ? Icons.folder_rounded
                              : Icons.folder_outlined,
                          size: 15,
                          color: selected
                              ? Theme.of(context).colorScheme.surface
                              : context.jmMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          entry.name,
                          style: TextStyle(
                            color: selected
                                ? Theme.of(context).colorScheme.surface
                                : context.jmOnSurface,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (entry.count > 0) ...[
                          const SizedBox(width: 6),
                          Text(
                            jmCount(entry.count),
                            style: TextStyle(
                              color: selected
                                  ? Theme.of(context).colorScheme.surface
                                        .withValues(alpha: 0.72)
                                  : context.jmSubtle,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: '管理收藏夹',
            child: JmPressable(
              key: const ValueKey('jm-favorite-folder-manage'),
              onTap: onManage,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: context.jmSurfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.create_new_folder_outlined,
                  size: 18,
                  color: JmColors.accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryCard extends StatelessWidget {
  const _LibraryCard({
    super.key,
    required this.comic,
    required this.position,
    required this.heroTag,
    required this.onTap,
  });

  final JmComicSummary comic;
  final JmReadingPosition? position;
  final Object heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = position != null
        ? '${position!.chapterTitle.isEmpty ? '继续阅读' : position!.chapterTitle} · 第${position!.page}页'
        : comic.author.isNotEmpty
        ? comic.author
        : 'JM${comic.id}';
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      semanticLabel: comic.displayTitle,
      pressedOpacity: 0.82,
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
                  radius: 18,
                  heroTag: heroTag,
                ),
                if (position != null)
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 8,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (position!.page / 20).clamp(0.04, 1),
                        minHeight: 3,
                        backgroundColor: Colors.white24,
                        color: Colors.white,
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
              fontSize: 12.5,
              height: 1.28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.15,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: context.jmMuted, fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}

class _LibrarySkeleton extends StatelessWidget {
  const _LibrarySkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 560
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: columns * 2,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 18,
            childAspectRatio: 0.62,
          ),
          itemBuilder: (context, index) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(child: JmSkeletonBox(height: 999, radius: 18)),
              const SizedBox(height: 8),
              const JmSkeletonBox(height: 11, radius: 6),
              const SizedBox(height: 5),
              SizedBox(
                width: 72,
                child: const JmSkeletonBox(height: 9, radius: 5),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ServicesSection extends StatelessWidget {
  const _ServicesSection({
    required this.loggedIn,
    required this.daily,
    required this.unread,
    required this.onDaily,
    required this.onTasks,
    required this.onNotifications,
    required this.onAnnouncements,
    required this.onTagBlock,
  });

  final bool loggedIn;
  final JmDailyData? daily;
  final int unread;
  final VoidCallback onDaily;
  final VoidCallback onTasks;
  final VoidCallback onNotifications;
  final VoidCallback onAnnouncements;
  final VoidCallback onTagBlock;

  @override
  Widget build(BuildContext context) {
    final signedCount = daily?.record.where((cell) => cell.signed).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JmSectionHeading(title: '常用服务', subtitle: '每天会用到的入口'),
        const SizedBox(height: 12),
        JmPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              JmListRow(
                icon: Icons.calendar_today_outlined,
                title: '每日签到',
                subtitle: !loggedIn
                    ? '登录后领取 JCoin 与 EXP'
                    : daily == null
                    ? '签到、补签和奖励记录'
                    : '本月已签 ${signedCount ?? 0} 天 · 补签 ${daily!.makeupUsed}/${daily!.makeupLimit}',
                onTap: onDaily,
              ),
              const JmDivider(),
              JmListRow(
                icon: Icons.task_alt_rounded,
                title: '任务中心',
                subtitle: loggedIn ? '查看进度与奖励' : '登录后查看任务',
                onTap: onTasks,
              ),
              const JmDivider(),
              JmListRow(
                icon: Icons.notifications_none_rounded,
                title: '站内通知',
                subtitle: unread > 0 ? '有 $unread 条未读' : '更新、互动与系统提醒',
                badge: unread,
                onTap: onNotifications,
              ),
              const JmDivider(),
              JmListRow(
                icon: Icons.campaign_outlined,
                title: '公告中心',
                subtitle: '版本公告与活动信息',
                onTap: onAnnouncements,
              ),
              const JmDivider(),
              JmListRow(
                icon: Icons.visibility_off_outlined,
                title: '标签屏蔽',
                subtitle: '管理不想在浏览中看到的标签',
                onTap: onTagBlock,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExploreSection extends StatelessWidget {
  const _ExploreSection({
    required this.onWeekly,
    required this.onBlogs,
    required this.onCommunity,
    required this.onGames,
    required this.onNovels,
    required this.onCreators,
    required this.onBonus,
    required this.onRoutes,
  });

  final VoidCallback onWeekly;
  final VoidCallback onBlogs;
  final VoidCallback onCommunity;
  final VoidCallback onGames;
  final VoidCallback onNovels;
  final VoidCallback onCreators;
  final VoidCallback onBonus;
  final VoidCallback onRoutes;

  @override
  Widget build(BuildContext context) {
    final entries = <(String, IconData, VoidCallback)>[
      ('周榜', Icons.leaderboard_outlined, onWeekly),
      ('专栏', Icons.article_outlined, onBlogs),
      ('讨论', Icons.forum_outlined, onCommunity),
      ('游戏', Icons.sports_esports_outlined, onGames),
      ('小说', Icons.menu_book_outlined, onNovels),
      ('创作', Icons.brush_outlined, onCreators),
      ('番赏', Icons.card_giftcard_outlined, onBonus),
      ('线路', Icons.alt_route_rounded, onRoutes),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JmSectionHeading(title: '发现更多', subtitle: 'JM 站内扩展功能'),
        const SizedBox(height: 12),
        JmPanel(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in entries)
                JmPressable(
                  onTap: entry.$3,
                  borderRadius: BorderRadius.circular(12),
                  pressedOpacity: 0.76,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: context.jmSurfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(entry.$2, size: 16, color: context.jmMuted),
                        const SizedBox(width: 6),
                        Text(
                          entry.$1,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReadingTip extends StatelessWidget {
  const _ReadingTip();

  @override
  Widget build(BuildContext context) {
    return JmPanel(
      color: context.jmSurfaceMuted,
      border: false,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.jmSurface,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.auto_stories_outlined, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '阅读进度会自动保存在本机；登录后收藏与追漫也会同步到账号。',
              style: TextStyle(
                color: context.jmMuted,
                fontSize: 10.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileFooter extends StatelessWidget {
  const _ProfileFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'JMora ${JmAppMetadata.versionLabel}',
          style: TextStyle(color: context.jmSubtle, fontSize: 9.5),
        ),
        const SizedBox(height: 4),
        Text(
          '无官方广告 · 内容权利归原权利人',
          style: TextStyle(color: context.jmSubtle, fontSize: 9),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.url, required this.name, required this.size});

  final String url;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: context.jmSurfaceMuted,
      alignment: Alignment.center,
      child: Text(
        name.trim().isEmpty ? 'J' : name.trim().characters.first,
        style: TextStyle(
          color: context.jmMuted,
          fontSize: size * 0.32,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.jmLine),
        color: context.jmSurface,
      ),
      child: ClipOval(
        child: url.trim().isEmpty
            ? fallback
            : JmBrowserImage(
                url: url,
                placeholder: fallback,
                loadingPlaceholder: fallback,
                errorPlaceholder: fallback,
              ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.accent = false});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent
            ? JmColors.accent.withValues(alpha: 0.12)
            : context.jmSurfaceMuted,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: accent ? JmColors.accent : context.jmMuted,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
