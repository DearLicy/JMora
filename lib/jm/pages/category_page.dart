import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';
import 'detail_page.dart';
import 'search_page.dart';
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
  int _resultsGeneration = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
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

  void _closeCategory() {
    _resultsGeneration++;
    setState(() {
      _selected = null;
      _loading = false;
      _loadingMore = false;
      _error = null;
    });
  }

  Future<void> _loadPage(int page) async {
    final category = _selected;
    if (category == null) return;
    // A new first page supersedes earlier sort, refresh and pagination work.
    final generation = page == 1 ? ++_resultsGeneration : _resultsGeneration;
    try {
      final result = await context.read<JmAppController>().api.filterCategory(
        page: page,
        category: category.id,
        order: _order,
      );
      if (!mounted || generation != _resultsGeneration) return;
      setState(() {
        final existing = page == 1 ? const <JmComicSummary>[] : _items;
        final seenIds = existing.map((item) => item.id).toSet();
        _items = [
          ...existing,
          ...result.items.where((item) => seenIds.add(item.id)),
        ];
        _page = page;
        // Totals can be absent and adjacent pages can overlap completely.
        _hasMore = result.items.isNotEmpty;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
      unawaited(_warmImages());
    } catch (error) {
      if (!mounted || generation != _resultsGeneration) return;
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
    if (!_hasMore || _loadingMore || _loading) return;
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
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.5);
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
                        padding: const EdgeInsets.only(bottom: 36),
                        children: [
                          JmContentFrame(
                            maxWidth: 1180,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                JmPageHeader(
                                  title: '分类',
                                  subtitle: '按题材、人气和更新时间发现作品',
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    12,
                                    20,
                                    8,
                                  ),
                                  actions: [
                                    JmRoundIconButton(
                                      icon: Icons.search_rounded,
                                      semanticLabel: '搜索',
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => const JmSearchPage(
                                            standalone: true,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    8,
                                    16,
                                    0,
                                  ),
                                  child: JmPanel(
                                    radius: 16,
                                    border: false,
                                    color: theme.colorScheme.surfaceContainer,
                                    padding: EdgeInsets.zero,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const JmSearchPage(
                                          standalone: true,
                                        ),
                                      ),
                                    ),
                                    child: SizedBox(
                                      height: 52,
                                      child: Row(
                                        children: [
                                          const SizedBox(width: 15),
                                          Icon(
                                            Icons.search_rounded,
                                            size: 20,
                                            color: muted,
                                          ),
                                          const SizedBox(width: 9),
                                          Text(
                                            '搜索作品、作者或标签',
                                            style: TextStyle(
                                              color: muted,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    24,
                                    20,
                                    12,
                                  ),
                                  child: const JmSectionHeading(
                                    title: '浏览分类',
                                    subtitle: '选择一个方向开始探索',
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final columns =
                                          constraints.maxWidth >= 900
                                          ? 4
                                          : constraints.maxWidth >= 560
                                          ? 3
                                          : 2;
                                      return GridView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount:
                                            (_catalog?.categories ?? []).length,
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: columns,
                                              crossAxisSpacing: 10,
                                              mainAxisSpacing: 10,
                                              childAspectRatio: 1.35,
                                            ),
                                        itemBuilder: (context, index) {
                                          final category =
                                              _catalog!.categories[index];
                                          return _CategoryRow(
                                            category: category,
                                            onTap: () =>
                                                _openCategory(category),
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                                if ((_catalog?.blocks ?? []).isNotEmpty) ...[
                                  const Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      20,
                                      26,
                                      20,
                                      12,
                                    ),
                                    child: JmSectionHeading(
                                      title: '热门标签',
                                      subtitle: '直接按标签找作品',
                                    ),
                                  ),
                                  for (final block in _catalog!.blocks)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        0,
                                        16,
                                        12,
                                      ),
                                      child: JmPanel(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              block.title,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: block.tags
                                                  .map(
                                                    (tag) => JmTagChip(
                                                      text: tag,
                                                      onTap: () =>
                                                          Navigator.of(
                                                            context,
                                                          ).push(
                                                            MaterialPageRoute<
                                                              void
                                                            >(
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
                          ),
                        ],
                      ),
                    )
            : Column(
                children: [
                  JmPageHeader(
                    title: _selected!.name,
                    subtitle: '${_items.length} 部作品',
                    leading: IconButton(
                      onPressed: _closeCategory,
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 19,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                    child: JmSegmentedControl<String>(
                      selected: _order,
                      onChanged: _changeOrder,
                      compact: true,
                      segments: const [
                        JmSegment(value: 'mr', label: '最近更新'),
                        JmSegment(value: 'mv', label: '人气最高'),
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
    return JmRefreshIndicator(
      onRefresh: () => _loadPage(1),
      child: GridView.builder(
        controller: _scroll,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        itemCount: _items.length + (_loadingMore ? 1 : 0),
        gridDelegate: jmComicGridDelegate(
          maxCrossAxisExtent: 218,
          mainAxisSpacing: 16,
          crossAxisSpacing: 12,
          childAspectRatio: 0.68,
        ),
        itemBuilder: (context, index) {
          if (index >= _items.length) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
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
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.onTap});

  final JmCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JmPanel(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.jmSurfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.auto_stories_outlined,
                  color: context.jmOnSurface,
                  size: 19,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.arrow_outward_rounded,
                color: context.jmMuted,
                size: 18,
              ),
            ],
          ),
          const Spacer(),
          Text(
            category.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Text(
            category.subCategories.isEmpty
                ? '浏览全部作品'
                : '${category.subCategories.length} 个子分类',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: context.jmMuted, fontSize: 10),
          ),
        ],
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
