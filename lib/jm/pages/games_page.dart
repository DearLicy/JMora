import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmGamesPage extends StatefulWidget {
  const JmGamesPage({super.key});

  @override
  State<JmGamesPage> createState() => _JmGamesPageState();
}

class _JmGamesPageState extends State<JmGamesPage> {
  final _scroll = ScrollController();
  JmGameCatalog? _catalog;
  String _category = '';
  int _page = 0;
  int _epoch = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;
  String? _loadMoreError;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients || _scroll.position.extentAfter > 520) return;
    unawaited(_load());
  }

  Future<void> _load({bool reset = false, bool manual = false}) async {
    if (_loadingMore && !reset) return;
    if (!reset && (!manual && _loadMoreError != null || !_hasMore)) return;
    final next = reset ? 1 : _page + 1;
    final epoch = reset ? ++_epoch : _epoch;
    setState(() {
      if (reset) {
        _loading = true;
        _loadingMore = false;
        _loadMoreError = null;
        _error = null;
      } else {
        _loadingMore = true;
        _loadMoreError = null;
      }
    });
    try {
      final catalog = await context.read<JmAppController>().api.getGames(
        page: next,
        category: _category,
      );
      if (!mounted || epoch != _epoch) return;
      final current = _catalog;
      final items = reset
          ? catalog.items
          : [
              ...?current?.items,
              ...catalog.items.where(
                (item) => !(current?.items ?? const []).any(
                  (old) => old.id == item.id,
                ),
              ),
            ];
      setState(() {
        _catalog = JmGameCatalog(
          items: items,
          hot: reset ? catalog.hot : current?.hot ?? const [],
          categories: reset
              ? catalog.categories
              : current?.categories ?? const [],
          total: catalog.total,
          page: catalog.page,
        );
        _page = catalog.page > 0 ? catalog.page : next;
        _hasMore =
            catalog.items.isNotEmpty &&
            (catalog.total <= 0 || items.length < catalog.total);
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (reset) {
          _error = error.toString();
        } else {
          _loadMoreError = error.toString();
        }
      });
    }
  }

  Future<void> _selectCategory(String slug) async {
    if (slug == _category) return;
    _epoch++;
    setState(() {
      _category = slug;
      _catalog = null;
      _page = 0;
      _hasMore = false;
      _loadingMore = false;
      _loadMoreError = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await _load(reset: true);
  }

  Future<void> _open(JmGame game) async {
    final uri = Uri.tryParse(game.link);
    if (uri == null || uri.scheme != 'https') {
      showJmMessage(context, '这个游戏没有可用的官方入口', error: true);
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final catalog = _catalog;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('JM 游戏'),
            Text(
              '官方收录的网页与移动游戏',
              style: TextStyle(color: muted, fontSize: 10.5),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1240,
          child: _loading
              ? const JmLoading(label: '正在整理游戏库')
              : _error != null
              ? JmErrorState(
                  message: _error!,
                  onRetry: () => _load(reset: true),
                )
              : catalog == null || catalog.items.isEmpty
              ? const JmEmptyState(title: '游戏库暂时没有内容')
              : JmRefreshIndicator(
                  color: JmColors.accent,
                  onRefresh: () => _load(reset: true),
                  child: CustomScrollView(
                    key: const ValueKey('jm-games-scroll'),
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                          child: SizedBox(
                            height: 38,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: catalog.categories.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 7),
                              itemBuilder: (context, index) {
                                final category = catalog.categories[index];
                                return JmTagChip(
                                  key: ValueKey(
                                    'jm-game-category-${category.slug}',
                                  ),
                                  text: category.name,
                                  active: category.slug == _category,
                                  onTap: () => _selectCategory(category.slug),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      if (catalog.hot.isNotEmpty && _category.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 6, 18, 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const JmSectionHeader(
                                  title: '热门游戏',
                                  subtitle: '最近点击最多的官方入口',
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 212,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: catalog.hot.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(width: 12),
                                    itemBuilder: (context, index) => SizedBox(
                                      width: 300,
                                      child: _GameCard(
                                        key: ValueKey(
                                          'jm-game-hot-${catalog.hot[index].id}',
                                        ),
                                        game: catalog.hot[index],
                                        compact: true,
                                        onTap: () => _open(catalog.hot[index]),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
                          child: JmSectionHeader(
                            title: _category.isEmpty ? '全部游戏' : '筛选结果',
                            subtitle: '共 ${catalog.total} 个入口',
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 44),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 390,
                                mainAxisSpacing: 13,
                                crossAxisSpacing: 13,
                                childAspectRatio: 1.62,
                              ),
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final game = catalog.items[index];
                            return _GameCard(
                              key: ValueKey('jm-game-item-${game.id}'),
                              game: game,
                              onTap: () => _open(game),
                            );
                          }, childCount: catalog.items.length),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 34),
                          child: _GamesPaginationFooter(
                            loading: _loadingMore,
                            error: _loadMoreError,
                            hasMore: _hasMore,
                            onLoadMore: () => unawaited(_load(manual: true)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _GamesPaginationFooter extends StatelessWidget {
  const _GamesPaginationFooter({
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

class _GameCard extends StatelessWidget {
  const _GameCard({
    super.key,
    required this.game,
    required this.onTap,
    this.compact = false,
  });

  final JmGame game;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.5);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            JmBrowserImage(
              url: game.cover,
              fit: BoxFit.cover,
              placeholder: ColoredBox(
                color: theme.colorScheme.surfaceContainerHigh,
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0x22000000),
                    Color(0xE6000000),
                  ],
                  stops: [0.16, 0.54, 1],
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: compact ? 12 : 15,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 17 : 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    game.plainDescription,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: 10.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (game.category.isNotEmpty)
                        _GamePill(text: game.category),
                      if (game.categoryType.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        _GamePill(text: game.categoryType),
                      ],
                      const Spacer(),
                      Icon(Icons.arrow_outward_rounded, color: muted, size: 16),
                    ],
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

class _GamePill extends StatelessWidget {
  const _GamePill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
