import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../models/jm_movie_models.dart' show JmMovieSummary;
import '../services/jm_image_preload.dart';
import '../services/jm_video_history_store.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_feature_strip.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_refresh_indicator.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_video_history_card.dart';
import '../widgets/jm_widgets.dart';
import 'detail_page.dart';
import 'movie_detail_page.dart';
import 'notifications_page.dart';
import 'reading_history_resume.dart';
import 'routes_sheet.dart';
import 'search_page.dart';

class JmHomePage extends StatefulWidget {
  const JmHomePage({
    super.key,
    this.videoHistoryStore = const JmVideoHistoryStore(),
  });

  final JmVideoHistoryStore videoHistoryStore;

  @override
  State<JmHomePage> createState() => _JmHomePageState();
}

class _JmHomePageState extends State<JmHomePage>
    with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();
  List<JmPromoteSection> _sections = const [];
  List<JmComicSummary> _latest = const [];
  List<JmVideoHistoryEntry> _videoHistory = const [];
  String? _error;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 1;
  int _unread = 0;
  bool? _lastLoggedIn;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
    unawaited(_loadVideoHistory());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadUnread());
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    unawaited(_loadVideoHistory());
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final api = context.read<JmAppController>().api;
      final values = await Future.wait<dynamic>([
        api.getPromote(),
        api.getLatest(1),
      ]);
      if (!mounted) return;
      setState(() {
        _sections = values[0] as List<JmPromoteSection>;
        _latest = (values[1] as JmPagedComics).items;
        _page = 1;
        _hasMore = _latest.isNotEmpty;
        _loading = false;
        _error = null;
      });
      unawaited(_warmFeedImages());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _loadVideoHistory() async {
    final history = await widget.videoHistoryStore.readAll();
    if (!mounted) return;
    setState(() => _videoHistory = history);
  }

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

  void _onScroll() {
    if (_loading || _loadingMore || !_hasMore || !_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 640) {
      unawaited(_loadMore());
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await context.read<JmAppController>().api.getLatest(
        _page + 1,
      );
      if (!mounted) return;
      final ids = _latest.map((item) => item.id).toSet();
      final next = result.items
          .where((item) => ids.add(item.id))
          .toList(growable: false);
      setState(() {
        _latest = [..._latest, ...next];
        _page += 1;
        _loadingMore = false;
        _hasMore = result.items.isNotEmpty && next.isNotEmpty;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _warmFeedImages() async {
    if (!mounted) return;
    final preferences = context.read<JmPreferencesController>();
    if (!preferences.preloadCovers) return;
    final urls = <String>[
      ..._latest.take(10).map((comic) => comic.coverUrl),
      ..._sections
          .expand((section) => section.items)
          .take(8)
          .map((comic) => comic.coverUrl),
    ];
    await preloadJmImages(context, urls, limit: preferences.preloadLimit);
  }

  Future<void> _loadUnread() async {
    if (!mounted) return;
    final controller = context.read<JmAppController>();
    final preferences = context.read<JmPreferencesController>();
    if (!controller.isLoggedIn || !preferences.unreadBadges) {
      if (_unread != 0 && mounted) setState(() => _unread = 0);
      return;
    }
    try {
      final unread = await controller.api.getUnreadNotificationCount();
      if (mounted) setState(() => _unread = unread);
    } catch (_) {
      // 未读角标失败不影响首页内容。
    }
  }

  void _openComic(JmComicSummary comic, String heroTag) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            JmDetailPage(id: comic.id, summary: comic, heroTag: heroTag),
      ),
    );
  }

  void _continueReading(JmReadingPosition item) {
    unawaited(openJmReadingHistoryEntry(context, item));
  }

  Widget _buildDesktop(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.read<JmAppController>();
    final promoted = _sections
        .expand((section) => section.items)
        .take(10)
        .toList(growable: false);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 22, 28, 12),
                child: Row(
                  children: [
                    Text(
                      '发现',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 28),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: JmPanel(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const JmSearchPage(standalone: true),
                              ),
                            ),
                            radius: 16,
                            border: false,
                            color: theme.colorScheme.surfaceContainer,
                            padding: EdgeInsets.zero,
                            child: SizedBox(
                              height: 52,
                              child: Row(
                                children: [
                                  const SizedBox(width: 16),
                                  Icon(
                                    Icons.search_rounded,
                                    size: 21,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.46),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    '搜索漫画、作者或 JM 号',
                                    style: TextStyle(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.46),
                                      fontSize: 13,
                                    ),
                                  ),
                                  const Spacer(),
                                  Icon(
                                    Icons.tune_rounded,
                                    size: 19,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.34),
                                  ),
                                  const SizedBox(width: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _DesktopAction(
                      icon: Icons.route_rounded,
                      label: controller.selectedRoute?.name ?? '线路',
                      onTap: () => showJmRoutesSheet(context),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: JmPrimaryShortcutStrip(horizontalPadding: 28),
            ),
            if (_videoHistory.isNotEmpty)
              SliverToBoxAdapter(
                child: _ContinueWatchingRail(
                  items: _videoHistory.take(6).toList(growable: false),
                  horizontalPadding: 28,
                  onTap: _openVideoHistory,
                  onRemove: _removeVideoHistory,
                ),
              ),
            if (promoted.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 16, 28, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const JmSectionHeading(title: '编辑精选'),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 250,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: promoted.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 15),
                          itemBuilder: (context, index) {
                            final comic = promoted[index];
                            return SizedBox(
                              width: 180,
                              child: JmComicCard(
                                comic: comic,
                                heroTag: 'jm-desktop-feature-${comic.id}',
                                onHover: () =>
                                    controller.api.prefetchAlbum(comic.id),
                                onTap: () => _openComic(
                                  comic,
                                  'jm-desktop-feature-${comic.id}',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 26, 28, 0),
                child: JmSectionHeading(
                  title: '推荐漫画',
                  actionLabel: '查看更多',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const JmSearchPage(standalone: true, initialTab: 1),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 44),
                child: _DesktopMasonry(
                  comics: _latest,
                  onOpen: _openComic,
                  onHover: (comic) => controller.api.prefetchAlbum(comic.id),
                ),
              ),
            ),
            if (_loadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 26),
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: JmColors.accent,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = context.watch<JmAppController>();
    context.watch<JmPreferencesController>();
    if (_lastLoggedIn != controller.isLoggedIn) {
      _lastLoggedIn = controller.isLoggedIn;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadUnread());
    }
    final width = MediaQuery.sizeOf(context).width;
    if (width >= JmBreakpoints.expanded &&
        !_loading &&
        _error == null &&
        _latest.isNotEmpty) {
      return _buildDesktop(context);
    }
    final featuredSection = _sections
        .where((section) => section.items.isNotEmpty)
        .firstOrNull;
    final featured =
        featuredSection?.items.take(10).toList(growable: false) ??
        const <JmComicSummary>[];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: JmRefreshIndicator(
          onRefresh: () => _load(silent: true),
          child: _loading && _sections.isEmpty
              ? const _HomeSkeleton()
              : _error != null && _sections.isEmpty
              ? ListView(
                  children: [
                    SizedBox(
                      height: 500,
                      child: JmErrorState(
                        message: _error!,
                        onRetry: () => _load(),
                      ),
                    ),
                  ],
                )
              : CustomScrollView(
                  controller: _scroll,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: JmHomeHeader(
                        onSearch: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const JmSearchPage(standalone: true),
                          ),
                        ),
                        onMessages: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const JmNotificationsPage(),
                          ),
                        ),
                        unread: _unread,
                      ),
                    ),
                    if (featured.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _HeroCarousel(
                          comics: featured.take(6).toList(growable: false),
                          onTap: (comic) =>
                              _openComic(comic, 'jm-home-hero-${comic.id}'),
                        ),
                      ),
                    const SliverToBoxAdapter(child: JmPrimaryShortcutStrip()),
                    if (controller.readingHistory.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _ContinueReadingRail(
                          items: controller.readingHistory
                              .take(6)
                              .toList(growable: false),
                          onTap: _continueReading,
                        ),
                      ),
                    if (_videoHistory.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _ContinueWatchingRail(
                          items: _videoHistory.take(6).toList(growable: false),
                          onTap: _openVideoHistory,
                          onRemove: _removeVideoHistory,
                        ),
                      ),
                    if (featured.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 22, 12, 12),
                          child: JmSectionHeader(
                            title:
                                featuredSection?.title.trim().isNotEmpty == true
                                ? featuredSection!.title
                                : '精选推荐',
                            action: '更多推荐',
                            onAction: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const JmSearchPage(standalone: true),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 222,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: featured.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final comic = featured[index];
                              return SizedBox(
                                width: 142,
                                child: JmComicCard(
                                  comic: comic,
                                  compact: true,
                                  heroTag: 'jm-home-featured-${comic.id}',
                                  onHover: () =>
                                      controller.api.prefetchAlbum(comic.id),
                                  onTap: () => _openComic(
                                    comic,
                                    'jm-home-featured-${comic.id}',
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 22, 12, 12),
                        child: JmSectionHeader(
                          title: '最近上新',
                          action: '全部上新',
                          onAction: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const JmSearchPage(
                                standalone: true,
                                initialTab: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
                      sliver: SliverGrid(
                        gridDelegate: jmComicGridDelegate(
                          maxCrossAxisExtent: 218,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.68,
                        ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final comic = _latest[index];
                          return JmComicCard(
                            comic: comic,
                            heroTag: 'jm-home-latest-${comic.id}',
                            onHover: () =>
                                controller.api.prefetchAlbum(comic.id),
                            onTap: () =>
                                _openComic(comic, 'jm-home-latest-${comic.id}'),
                          );
                        }, childCount: _latest.length),
                      ),
                    ),
                    if (_loadingMore)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 28),
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: JmColors.accent,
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

class JmHomeHeader extends StatelessWidget {
  const JmHomeHeader({
    super.key,
    required this.onSearch,
    required this.onMessages,
    required this.unread,
  });

  final VoidCallback onSearch;
  final VoidCallback onMessages;
  final int unread;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.asset(
                  'assets/brand/jm_logo_72.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'JMora',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.75,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '无广告',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.48),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              JmRoundIconButton(
                key: const ValueKey('jm-home-messages'),
                icon: Icons.notifications_none_rounded,
                badge: unread,
                semanticLabel: '站内通知',
                onTap: onMessages,
              ),
            ],
          ),
          const SizedBox(height: 15),
          JmPanel(
            key: const ValueKey('jm-home-search'),
            onTap: onSearch,
            radius: 16,
            border: false,
            color: theme.colorScheme.surfaceContainer,
            padding: EdgeInsets.zero,
            child: SizedBox(
              height: 52,
              child: Row(
                children: [
                  const SizedBox(width: 15),
                  Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      '搜索漫画、作者或 JM 号',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.42,
                        ),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.tune_rounded,
                    size: 19,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.34),
                  ),
                  const SizedBox(width: 15),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueReadingRail extends StatelessWidget {
  const _ContinueReadingRail({required this.items, required this.onTap});

  final List<JmReadingPosition> items;
  final ValueChanged<JmReadingPosition> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, 12),
          child: JmSectionHeading(title: '继续阅读', subtitle: '从上次停下的位置继续'),
        ),
        SizedBox(
          height: 108,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              return SizedBox(
                width: 286,
                child: JmPanel(
                  padding: const EdgeInsets.all(10),
                  onTap: () => onTap(item),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 62,
                        height: 86,
                        child: JmCoverImage(
                          url: item.coverUrl,
                          title: item.albumTitle,
                          radius: 13,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item.displayTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.28,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              item.progressLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.jmMuted,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 9),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: JmColors.accent.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    item.kindLabel,
                                    style: const TextStyle(
                                      color: JmColors.accent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                const Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: JmColors.accent,
                                  size: 17,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '继续',
                                  style: TextStyle(
                                    color: context.jmOnSurface,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ContinueWatchingRail extends StatelessWidget {
  const _ContinueWatchingRail({
    required this.items,
    required this.onTap,
    required this.onRemove,
    this.horizontalPadding = 16,
  });

  final List<JmVideoHistoryEntry> items;
  final ValueChanged<JmVideoHistoryEntry> onTap;
  final ValueChanged<JmVideoHistoryEntry> onRemove;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            22,
            horizontalPadding,
            12,
          ),
          child: const JmSectionHeading(
            title: '继续观看',
            subtitle: '电影、视频与写真从上次位置继续',
          ),
        ),
        SizedBox(
          height: 168,
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return JmVideoHistoryCard(
                entry: item,
                onTap: () => onTap(item),
                onRemove: () => onRemove(item),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.comics, required this.onTap});

  final List<JmComicSummary> comics;
  final ValueChanged<JmComicSummary> onTap;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  static const _minimumCycles = 10000;

  late final PageController _controller;
  Timer? _timer;
  late int _absolutePage;
  int _index = 0;
  bool _tickerEnabled = false;
  bool _userScrolling = false;
  bool _disposed = false;

  int get _loopCount => widget.comics.length;

  @override
  void initState() {
    super.initState();
    _absolutePage =
        ((_minimumCycles + _loopCount - 1) ~/ _loopCount) * _loopCount;
    _controller = PageController(
      initialPage: _absolutePage,
      viewportFraction: 0.92,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = TickerMode.of(context);
    if (enabled == _tickerEnabled) return;
    _tickerEnabled = enabled;
    if (enabled) {
      _scheduleNext();
    } else {
      _timer?.cancel();
    }
  }

  void _scheduleNext() {
    _timer?.cancel();
    if (_disposed || !_tickerEnabled || _userScrolling || _loopCount <= 1) {
      return;
    }
    _timer = Timer(const Duration(seconds: 5), _advance);
  }

  Future<void> _advance() async {
    if (_disposed || !mounted || !_tickerEnabled || !_controller.hasClients) {
      _scheduleNext();
      return;
    }
    await _controller.animateToPage(
      _absolutePage + 1,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
    );
    if (!_disposed && mounted) _scheduleNext();
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _userScrolling = true;
      _timer?.cancel();
    } else if (notification is ScrollEndNotification && _userScrolling) {
      _userScrolling = false;
      _scheduleNext();
    }
    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.comics.isEmpty) return const SizedBox.shrink();
    final height = MediaQuery.sizeOf(context).width < 700 ? 228.0 : 250.0;
    return Column(
      children: [
        SizedBox(
          height: height,
          child: Semantics(
            label: '精选推荐，第 ${_index + 1} 张，共 $_loopCount 张',
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScrollNotification,
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (value) {
                  setState(() {
                    _absolutePage = value;
                    _index = value % _loopCount;
                  });
                },
                itemBuilder: (context, index) {
                  final comic = widget.comics[index % _loopCount];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _HeroSlide(
                      comic: comic,
                      onTap: () => widget.onTap(comic),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.comics.length, (index) {
            final active = index == _index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 18 : 5,
              height: 5,
              decoration: BoxDecoration(
                color: active
                    ? JmColors.accent
                    : Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(99),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _HeroSlide extends StatelessWidget {
  const _HeroSlide({required this.comic, required this.onTap});

  final JmComicSummary comic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        pressedOpacity: 0.86,
        child: Stack(
          fit: StackFit.expand,
          children: [
            JmCoverImage(
              url: comic.coverUrl,
              title: comic.displayTitle,
              heroTag: 'jm-home-hero-${comic.id}',
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xE6000000)],
                  stops: [0.35, 1],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 15,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  JmGlassChip(
                    text: comic.category.isEmpty ? '精选' : comic.category,
                    icon: Icons.local_fire_department_rounded,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    comic.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  if (comic.author.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      comic.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.menu_book_rounded,
                          color: JmColors.ink,
                          size: 16,
                        ),
                        SizedBox(width: 3),
                        Text(
                          '立即阅读',
                          style: TextStyle(
                            color: JmColors.ink,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DesktopAction extends StatelessWidget {
  const _DesktopAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: label,
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Icon(icon, size: 21),
        ),
      ),
    );
  }
}

class _DesktopMasonry extends StatelessWidget {
  const _DesktopMasonry({
    required this.comics,
    required this.onOpen,
    required this.onHover,
  });

  final List<JmComicSummary> comics;
  final void Function(JmComicSummary comic, String heroTag) onOpen;
  final ValueChanged<JmComicSummary> onHover;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = (width / 226).floor().clamp(2, 7);
        final gap = width < 1100 ? 16.0 : 22.0;
        final buckets = List.generate(columns, (_) => <int>[]);
        final heights = List<double>.filled(columns, 0);
        for (var index = 0; index < comics.length; index++) {
          var shortest = 0;
          for (var column = 1; column < columns; column++) {
            if (heights[column] < heights[shortest]) shortest = column;
          }
          buckets[shortest].add(index);
          final ratio = 0.66 + (index % 4) * 0.018;
          heights[shortest] += 1 / ratio + 0.34;
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var column = 0; column < columns; column++) ...[
              if (column > 0) SizedBox(width: gap),
              Expanded(
                child: Column(
                  children: [
                    for (
                      var bucketIndex = 0;
                      bucketIndex < buckets[column].length;
                      bucketIndex++
                    ) ...[
                      if (bucketIndex > 0) SizedBox(height: gap),
                      Builder(
                        builder: (context) {
                          final index = buckets[column][bucketIndex];
                          final comic = comics[index];
                          final tag = 'jm-desktop-latest-${comic.id}';
                          return _DesktopComicCard(
                            comic: comic,
                            ratio: 0.66 + (index % 4) * 0.018,
                            heroTag: tag,
                            onHover: () => onHover(comic),
                            onTap: () => onOpen(comic, tag),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DesktopComicCard extends StatelessWidget {
  const _DesktopComicCard({
    required this.comic,
    required this.ratio,
    required this.heroTag,
    required this.onTap,
    required this.onHover,
  });

  final JmComicSummary comic;
  final double ratio;
  final Object heroTag;
  final VoidCallback onTap;
  final VoidCallback onHover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return JmPressable(
      onTap: onTap,
      onHover: onHover,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: ratio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  JmCoverImage(
                    url: comic.coverUrl,
                    title: comic.displayTitle,
                    radius: 18,
                    heroTag: heroTag,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x88000000)],
                        stops: [0.62, 1],
                      ),
                    ),
                  ),
                  if (comic.category.isNotEmpty)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: JmGlassChip(
                        text: comic.subCategory.isNotEmpty
                            ? comic.subCategory
                            : comic.category,
                      ),
                    ),
                  Positioned(
                    left: 11,
                    right: 11,
                    bottom: 10,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_stories_rounded,
                          color: Colors.white70,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'JM${comic.id}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.favorite_border_rounded,
                          color: Colors.white54,
                          size: 12,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 9, 4, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  comic.displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.38,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.15,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: JmColors.accent.withValues(alpha: 0.13),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        comic.author.trim().isEmpty
                            ? 'J'
                            : comic.author.trim().characters.first,
                        style: const TextStyle(
                          color: JmColors.accent,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        comic.author.isEmpty ? 'JM 作者' : comic.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, fontSize: 10),
                      ),
                    ),
                    if (comic.updateAt > 0)
                      Text(
                        _desktopRelativeTime(comic.updateAt),
                        style: TextStyle(color: muted, fontSize: 9.5),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      children: [
        const Row(
          children: [
            JmSkeletonBox(width: 28, height: 28, radius: 9),
            SizedBox(width: 8),
            JmSkeletonBox(width: 78, height: 20, radius: 7),
          ],
        ),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(child: JmSkeletonBox(height: 46, radius: 15)),
            SizedBox(width: 10),
            JmSkeletonBox(width: 46, height: 46, radius: 15),
          ],
        ),
        const SizedBox(height: 15),
        const Row(
          children: [
            JmSkeletonBox(width: 112, height: 76, radius: 18),
            SizedBox(width: 9),
            JmSkeletonBox(width: 112, height: 76, radius: 18),
            SizedBox(width: 9),
            Expanded(child: JmSkeletonBox(height: 76, radius: 18)),
          ],
        ),
        const SizedBox(height: 18),
        const JmSkeletonBox(height: 276, radius: 22),
        const SizedBox(height: 22),
        const Row(
          children: [
            JmSkeletonBox(width: 112, height: 20, radius: 7),
            Spacer(),
            JmSkeletonBox(width: 54, height: 12, radius: 6),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemBuilder: (context, index) => const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: JmSkeletonBox(height: 999, radius: 18)),
              SizedBox(height: 9),
              JmSkeletonBox(height: 12, radius: 6),
              SizedBox(height: 5),
              JmSkeletonBox(width: 88, height: 9, radius: 5),
            ],
          ),
        ),
      ],
    );
  }
}

String _desktopRelativeTime(int timestamp) {
  final at = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
  final diff = DateTime.now().difference(at);
  if (diff.inMinutes < 1) return '刚刚';
  if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
  if (diff.inDays < 1) return '${diff.inHours} 小时前';
  if (diff.inDays < 30) return '${diff.inDays} 天前';
  return '${at.month}/${at.day}';
}
