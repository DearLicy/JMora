import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_widgets.dart';
import 'detail_page.dart';

class JmWeeklyPage extends StatefulWidget {
  const JmWeeklyPage({super.key});

  @override
  State<JmWeeklyPage> createState() => _JmWeeklyPageState();
}

class _JmWeeklyPageState extends State<JmWeeklyPage> {
  JmWeeklyCatalog? _catalog;
  List<JmComicSummary> _items = const [];
  String _categoryId = '';
  String _type = '';
  int _page = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _catalogLoading = true;
  String? _error;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadCatalog();
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    try {
      final catalog = await context
          .read<JmAppController>()
          .api
          .getWeeklyCatalog();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _catalogLoading = false;
        _categoryId = catalog.categories.isEmpty
            ? ''
            : catalog.categories.first.id;
        _type = catalog.types.isEmpty ? 'manga' : catalog.types.first.id;
      });
      await _load(reset: true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _catalogLoading = false;
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loadingMore || _categoryId.isEmpty || _type.isEmpty) return;
    final nextPage = reset ? 1 : _page + 1;
    if (!reset && _total > 0 && _items.length >= _total) return;
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final result = await context.read<JmAppController>().api.getWeeklyComics(
        categoryId: _categoryId,
        type: _type,
        page: nextPage,
      );
      if (!mounted) return;
      setState(() {
        _items = reset
            ? result.items
            : [
                ..._items,
                ...result.items.where(
                  (item) => !_items.any((old) => old.id == item.id),
                ),
              ];
        _page = nextPage;
        _total = result.total;
        _loading = false;
        _loadingMore = false;
      });
      unawaited(_warm());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _warm() async {
    await preloadJmImages(
      context,
      _items.map((item) => item.coverUrl),
      limit: 16,
    );
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 480) {
      unawaited(_load());
    }
  }

  Future<void> _selectCategory(String id) async {
    if (id == _categoryId) return;
    setState(() {
      _categoryId = id;
      _items = const [];
      _page = 1;
      _total = 0;
    });
    await _load(reset: true);
  }

  Future<void> _selectType(String id) async {
    if (id == _type) return;
    setState(() {
      _type = id;
      _items = const [];
      _page = 1;
      _total = 0;
    });
    await _load(reset: true);
  }

  void _open(JmComicSummary comic) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmDetailPage(
          id: comic.id,
          summary: comic,
          heroTag: 'jm-week-${comic.id}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('JM 周榜'),
            Text(
              '每期榜单 · 只看作品，不看广告',
              style: TextStyle(color: muted, fontSize: 10.5),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1480,
          child: _catalogLoading
              ? const JmLoading(label: '正在读取本周榜单')
              : CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        child: SizedBox(
                          height: 38,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _catalog?.categories.length ?? 0,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 7),
                            itemBuilder: (context, index) {
                              final category = _catalog!.categories[index];
                              return JmTagChip(
                                text: category.title,
                                active: category.id == _categoryId,
                                onTap: () => _selectCategory(category.id),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                        child: Row(
                          children: [
                            for (final type in _catalog?.types ?? const [])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: JmTagChip(
                                  text: type.title.isEmpty ? '全部' : type.title,
                                  active: type.id == _type,
                                  onTap: () => _selectType(type.id),
                                ),
                              ),
                            const Spacer(),
                            Text(
                              '共 $_total 部',
                              style: TextStyle(color: muted, fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_loading)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: JmLoading(label: '正在排榜'),
                      )
                    else if (_error != null && _items.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: JmErrorState(
                          message: _error!,
                          onRetry: () => _load(reset: true),
                        ),
                      )
                    else if (_items.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: JmEmptyState(
                          title: '这一期还没有作品',
                          message: '换一个分类或稍后刷新。',
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 44),
                        sliver: SliverGrid(
                          gridDelegate: jmComicGridDelegate(),
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final comic = _items[index];
                            return Stack(
                              children: [
                                Positioned.fill(
                                  child: JmComicCard(
                                    comic: comic,
                                    heroTag: 'jm-week-${comic.id}',
                                    onHover: () => context
                                        .read<JmAppController>()
                                        .api
                                        .prefetchAlbum(comic.id),
                                    onTap: () => _open(comic),
                                  ),
                                ),
                                Positioned(
                                  left: 10,
                                  top: 10,
                                  child: _RankBadge(rank: index + 1),
                                ),
                              ],
                            );
                          }, childCount: _items.length),
                        ),
                      ),
                    if (_loadingMore)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 32),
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

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final color = switch (rank) {
      1 => JmColors.gold,
      2 => const Color(0xFFD9DDE6),
      3 => const Color(0xFFD99B72),
      _ => Colors.white.withValues(alpha: 0.9),
    };
    return Container(
      width: 29,
      height: 29,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: rank <= 3
            ? JmColors.ink.withValues(alpha: 0.82)
            : Colors.black45,
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.72)),
      ),
      child: Text(
        '$rank',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
