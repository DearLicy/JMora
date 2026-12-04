import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';
import 'detail_page.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmCategoryPage extends StatefulWidget {
  const JmCategoryPage({super.key});

  @override
  State<JmCategoryPage> createState() => _JmCategoryPageState();
}

class _JmCategoryPageState extends State<JmCategoryPage>
    with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();
  JmCategoryCatalog? _catalog;
  JmCategory? _selected;
  List<JmComicSummary> _items = const [];
  int _page = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String _order = 'mv';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadCatalog();
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_selected == null || !_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 450) {
      _loadMore();
    }
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final catalog = await context.read<JmAppController>().api.getCategories();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _openCategory(JmCategory category) async {
    setState(() {
      _selected = category;
      _items = const [];
      _page = 0;
      _loading = true;
      _error = null;
    });
    await _loadPage(1);
  }

  Future<void> _loadPage(int page) async {
    final category = _selected;
    if (category == null) return;
    try {
      final result = await context.read<JmAppController>().api.filterCategory(
        page: page,
        category: category.id,
        order: _order,
      );
      if (!mounted) return;
      setState(() {
        _items = page == 1
            ? result.items
            : [
                ..._items,
                ...result.items.where(
                  (item) => !_items.any((old) => old.id == item.id),
                ),
              ];
        _page = page;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
      unawaited(_warmImages());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _warmImages() async {
    if (!mounted) return;
    final preferences = context.read<JmPreferencesController>();
    if (!preferences.preloadCovers) return;
    await preloadJmImages(
      context,
      _items.map((comic) => comic.coverUrl),
      limit: preferences.preloadLimit,
    );
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _loading) return;
    setState(() => _loadingMore = true);
    await _loadPage(_page + 1);
  }

  Future<void> _changeOrder(String order) async {
    _order = order;
    setState(() => _loading = true);
    await _loadPage(1);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _selected == null
            ? _loading
                  ? const JmLoading(label: '正在整理分类')
                  : _error != null
                  ? JmErrorState(message: _error!, onRetry: _loadCatalog)
                  : JmRefreshIndicator(
                      color: JmColors.accent,
                      onRefresh: _loadCatalog,
                      child: ListView(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
                        children: [
                          const Text(
                            '分类',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '沿着口味，找到下一本',
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                          const SizedBox(height: 18),
                          ...(_catalog?.categories ?? []).map(
                            (category) => _CategoryRow(
                              category: category,
                              onTap: () => _openCategory(category),
                            ),
                          ),
                          if ((_catalog?.blocks ?? []).isNotEmpty) ...[
                            const SizedBox(height: 18),
                            ...(_catalog!.blocks).map(
                              (block) => Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      block.title,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: block.tags
                                          .map(
                                            (tag) => JmTagChip(
                                              text: tag,
                                              onTap: () =>
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute<void>(
                                                      builder: (_) =>
                                                          JmCategoryTagPage(
                                                            tag: tag,
                                                          ),
                                                    ),
                                                  ),
                                            ),
                                          )
                                          .toList(growable: false),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 20, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => setState(() => _selected = null),
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 19,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            _selected!.name,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        JmTagChip(
                          text: '最近更新',
                          active: _order == 'mr',
                          onTap: () => _changeOrder('mr'),
                        ),
                        const SizedBox(width: 7),
                        JmTagChip(
                          text: '人气',
                          active: _order == 'mv',
                          onTap: () => _changeOrder('mv'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: _buildResults()),
                ],
              ),
      ),
    );
  }

  Widget _buildResults() {
    if (_loading) return const JmLoading(label: '正在加载分类');
    if (_error != null && _items.isEmpty) {
      return JmErrorState(message: _error!, onRetry: () => _loadPage(1));
    }
    if (_items.isEmpty) {
      return JmEmptyState(
        title: '这个分类还没有内容',
        icon: Icons.inbox_rounded,
        action: FilledButton(
          onPressed: () => _loadPage(1),
          child: const Text('刷新'),
        ),
      );
    }
    return GridView.builder(
      controller: _scroll,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
      itemCount: _items.length + (_loadingMore ? 1 : 0),
      gridDelegate: jmComicGridDelegate(
        maxCrossAxisExtent: 218,
        mainAxisSpacing: 14,
        crossAxisSpacing: 12,
        childAspectRatio: 0.68,
      ),
      itemBuilder: (context, index) {
        if (index >= _items.length) {
          return const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: JmColors.accent,
            ),
          );
        }
        final comic = _items[index];
        final tag = 'jm-category-${comic.id}';
        return JmComicCard(
          comic: comic,
          heroTag: tag,
          onHover: () =>
              context.read<JmAppController>().api.prefetchAlbum(comic.id),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  JmDetailPage(id: comic.id, summary: comic, heroTag: tag),
            ),
          ),
        );
      },
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.onTap});

  final JmCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: JmPressable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          semanticLabel: category.name,
          child: Container(
            padding: const EdgeInsets.fromLTRB(13, 12, 10, 12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: JmColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.auto_stories_rounded,
                    color: JmColors.accent,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (category.subCategories.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          category.subCategories
                              .map((item) => item.name)
                              .join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.42,
                            ),
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                  size: 21,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class JmCategoryTagPage extends StatefulWidget {
  const JmCategoryTagPage({super.key, required this.tag});

  final String tag;

  @override
  State<JmCategoryTagPage> createState() => _JmCategoryTagPageState();
}

class _JmCategoryTagPageState extends State<JmCategoryTagPage> {
  List<JmComicSummary> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await context.read<JmAppController>().api.search(
        widget.tag,
        1,
      );
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('#${widget.tag}')),
      body: _loading
          ? const JmLoading()
          : _error != null
          ? JmErrorState(message: _error!, onRetry: _load)
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 44),
              itemCount: _items.length,
              gridDelegate: jmComicGridDelegate(),
              itemBuilder: (context, index) {
                final comic = _items[index];
                return JmComicCard(
                  comic: comic,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          JmDetailPage(id: comic.id, summary: comic),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
