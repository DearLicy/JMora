import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_feature_strip.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_refresh_indicator.dart';
import '../widgets/jm_widgets.dart';
import 'detail_page.dart';
import 'notifications_page.dart';
import 'routes_sheet.dart';
import 'search_page.dart';

class JmHomePage extends StatefulWidget {
  const JmHomePage({super.key});

  @override
  State<JmHomePage> createState() => _JmHomePageState();
}

class _JmHomePageState extends State<JmHomePage>
    with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();
  List<JmPromoteSection> _sections = const [];
  List<JmComicSummary> _latest = const [];
  String? _error;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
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

  void _openComic(JmComicSummary comic, String heroTag) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            JmDetailPage(id: comic.id, summary: comic, heroTag: heroTag),
      ),
    );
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
                          child: JmPressable(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const JmSearchPage(standalone: true),
                              ),
                            ),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: theme.dividerColor.withValues(
                                    alpha: 0.34,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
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
              child: Padding(
                padding: EdgeInsets.fromLTRB(28, 4, 28, 8),
                child: JmFeatureStrip(desktop: true),
              ),
            ),
            if (promoted.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 16, 28, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const JmSectionHeader(
                        title: '编辑精选',
                        subtitle: '从本周推荐中挑一些值得打开的',
                      ),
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
                child: JmSectionHeader(
                  title: '推荐漫画',
                  subtitle: '按瀑布流浏览刚刚更新的作品',
                  action: '查看更多',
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
    final theme = Theme.of(context);
    final controller = context.watch<JmAppController>();
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final width = MediaQuery.sizeOf(context).width;
    if (width >= JmBreakpoints.expanded &&
        !_loading &&
        _error == null &&
        _latest.isNotEmpty) {
      return _buildDesktop(context);
    }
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
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: Image.asset(
                                    'assets/brand/jm_logo_72.png',
                                    width: 28,
                                    height: 28,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'JMora',
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.7,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '无广告阅读',
                                  style: TextStyle(color: muted, fontSize: 10),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Material(
                                    color: theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(15),
                                    child: InkWell(
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => const JmSearchPage(
                                            standalone: true,
                                          ),
                                        ),
                                      ),
                                      borderRadius: BorderRadius.circular(15),
                                      child: SizedBox(
                                        height: 46,
                                        child: Row(
                                          children: [
                                            const SizedBox(width: 14),
                                            Icon(
                                              Icons.search_rounded,
                                              size: 20,
                                              color: theme.colorScheme.onSurface
                                                  .withValues(alpha: 0.38),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '搜索漫画、作者或 JM 号',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: theme
                                                    .colorScheme
                                                    .onSurface
                                                    .withValues(alpha: 0.42),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Material(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(15),
                                  child: InkWell(
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            const JmNotificationsPage(),
                                      ),
                                    ),
                                    borderRadius: BorderRadius.circular(15),
                                    child: SizedBox(
                                      width: 46,
                                      height: 46,
                                      child: Icon(
                                        Icons.mail_outline_rounded,
                                        color: theme.colorScheme.onSurface,
                                        size: 21,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                        child: InkWell(
                          onTap: () => showJmRoutesSheet(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: JmColors.mint,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  controller.selectedRoute?.name ?? '正在选择线路',
                                  style: const TextStyle(
                                    color: JmColors.mint,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (controller.selectedRoute?.latencyMs !=
                                    null) ...[
                                  const SizedBox(width: 7),
                                  Text(
                                    '${controller.selectedRoute!.latencyMs!.toStringAsFixed(0)} ms',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: JmColors.muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_sections.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _HeroCarousel(
                          comics: _sections
                              .expand((section) => section.items)
                              .take(6)
                              .toList(growable: false),
                          onTap: (comic) =>
                              _openComic(comic, 'jm-home-hero-${comic.id}'),
                        ),
                      ),
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: JmFeatureStrip(),
                      ),
                    ),
                    for (var i = 1; i < _sections.length && i < 5; i++)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 27),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: JmSectionHeader(
                                  title: _sections[i].title.isEmpty
                                      ? '继续探索'
                                      : _sections[i].title,
                                  subtitle:
                                      '${_sections[i].items.length} 部精选作品',
                                  action: '查看全部',
                                  onAction: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => JmSearchPage(
                                        standalone: true,
                                        initialQuery: _sections[i].title,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 13),
                              SizedBox(
                                height: 238,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  itemCount: _sections[i].items.length,
                                  separatorBuilder: (context, index) =>
                                      const SizedBox(width: 11),
                                  itemBuilder: (context, index) {
                                    final comic = _sections[i].items[index];
                                    return SizedBox(
                                      width: 154,
                                      child: JmComicCard(
                                        comic: comic,
                                        heroTag:
                                            'jm-home-${_sections[i].id}-${comic.id}',
                                        onTap: () => _openComic(
                                          comic,
                                          'jm-home-${_sections[i].id}-${comic.id}',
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
                        padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                        child: JmSectionHeader(
                          title: '刚刚更新',
                          subtitle: '来自服务端的最新上架',
                          action: '更多',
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
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 44),
                      sliver: SliverGrid(
                        gridDelegate: jmComicGridDelegate(),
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

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.comics, required this.onTap});

  final List<JmComicSummary> comics;
  final ValueChanged<JmComicSummary> onTap;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || widget.comics.length < 2) return;
      final next = (_index + 1) % widget.comics.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.comics.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        SizedBox(
          height: 410,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.comics.length,
            onPageChanged: (index) => setState(() => _index = index),
            itemBuilder: (context, index) {
              final comic = widget.comics[index];
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: GestureDetector(
                  onTap: () => widget.onTap(comic),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        JmCoverImage(
                          url: comic.coverUrl,
                          title: comic.displayTitle,
                          radius: 26,
                          heroTag: 'jm-home-hero-${comic.id}',
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x06000000),
                                Color(0x14000000),
                                Color(0xEE000000),
                              ],
                              stops: [0.3, 0.58, 1],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 17,
                          top: 17,
                          child: JmGlassChip(
                            text: comic.category.isEmpty
                                ? '精选'
                                : comic.category,
                            icon: Icons.local_fire_department_rounded,
                          ),
                        ),
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: 22,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                comic.displayTitle,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  height: 1.16,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.auto_stories_rounded,
                                    color: JmColors.accentSoft,
                                    size: 15,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'JM${comic.id}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  const Text(
                                    '立即阅读',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 15,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.comics.length, (index) {
            final active = index == _index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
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
      hoverScale: 1.012,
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
