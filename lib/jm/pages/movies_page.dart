import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/jm_api.dart';
import '../layout/jm_layout.dart';
import '../models/jm_movie_models.dart';
import '../services/jm_image_preload.dart';
import '../services/jm_video_history_store.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';
import 'movie_detail_page.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmMoviesPage extends StatefulWidget {
  const JmMoviesPage({
    super.key,
    this.historyStore = const JmVideoHistoryStore(),
  });

  final JmVideoHistoryStore historyStore;

  @override
  State<JmMoviesPage> createState() => _JmMoviesPageState();
}

class _JmMoviesPageState extends State<JmMoviesPage>
    with AutomaticKeepAliveClientMixin {
  static const _types = <(String, String, IconData)>[
    ('movie', '电影', Icons.movie_outlined),
    ('video', '视频', Icons.video_library_outlined),
    ('cos', '写真', Icons.photo_camera_back_outlined),
  ];

  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _type = 'movie';
  String _query = '';
  List<JmMovieSummary> _items = const [];
  List<JmVideoHistoryEntry> _history = const [];
  int _page = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
    unawaited(_loadHistory());
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loading || _loadingMore) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 420) {
      _loadMore();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final page = await context.read<JmApi>().getMovies(
        1,
        videoType: _type,
        searchQuery: _query,
      );
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _total = page.total;
        _loading = false;
      });
      unawaited(_warmImages());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _loadHistory() async {
    final history = await widget.historyStore.readAll();
    if (!mounted) return;
    setState(() => _history = history);
  }

  Future<void> _refreshAll() async {
    await Future.wait([_load(), _loadHistory()]);
  }

  Future<void> _warmImages() async {
    if (!mounted) return;
    await preloadJmImages(
      context,
      _items.map((movie) => movie.photo),
      limit: 12,
    );
  }

  Future<void> _loadMore() async {
    if (_items.length >= _total && _total > 0) return;
    setState(() => _loadingMore = true);
    try {
      final next = _page + 1;
      final page = await context.read<JmApi>().getMovies(
        next,
        videoType: _type,
        searchQuery: _query,
      );
      if (!mounted) return;
      setState(() {
        _page = next;
        _items = [..._items, ...page.items];
        _total = page.total;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _submitSearch() {
    FocusScope.of(context).unfocus();
    final value = _search.text.trim();
    if (value == _query) return;
    setState(() => _query = value);
    _load();
  }

  void _selectType(String value) {
    if (_type == value) return;
    setState(() => _type = value);
    _load();
  }

  Future<void> _openMovie(
    JmMovieSummary movie, {
    bool resume = false,
    String? typeOverride,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmMovieDetailPage(
          id: movie.id,
          videoType:
              typeOverride ??
              (movie.videoType.isEmpty ? _type : movie.videoType),
          summary: movie,
          autoPlay: resume,
        ),
      ),
    );
    if (mounted) unawaited(_loadHistory());
  }

  Future<void> _removeHistory(String contentId) async {
    await widget.historyStore.remove(contentId);
    await _loadHistory();
  }

  Future<void> _openHistory(JmVideoHistoryEntry entry) async {
    await _openMovie(
      JmMovieSummary(
        id: entry.contentId,
        title: entry.title,
        photo: entry.poster,
        date: '',
        views: 0,
        videoType: entry.videoType,
        duration: jmDurationLabel(entry.duration.inSeconds),
        description: '',
      ),
      resume: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: JmContentFrame(
          maxWidth: 1180,
          child: Column(
            children: [
              JmPageHeader(
                title: '影片',
                subtitle: '电影、视频与写真',
                actions: [
                  JmRoundIconButton(
                    icon: Icons.refresh_rounded,
                    semanticLabel: '刷新影片',
                    onTap: _loading ? () {} : _refreshAll,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: JmSegmentedControl<String>(
                  selected: _type,
                  onChanged: _selectType,
                  compact: true,
                  segments: _types
                      .map(
                        (type) => JmSegment(
                          value: type.$1,
                          label: type.$2,
                          icon: type.$3,
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submitSearch(),
                  decoration: InputDecoration(
                    hintText: '搜索影片、演员或关键词',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _search.clear();
                              _submitSearch();
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : JmRefreshIndicator(
                        onRefresh: _refreshAll,
                        child: CustomScrollView(
                          controller: _scroll,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          slivers: [
                            if (_history.isNotEmpty)
                              SliverToBoxAdapter(
                                child: _MovieHistorySection(
                                  entries: _history,
                                  onOpen: _openHistory,
                                  onRemove: _removeHistory,
                                ),
                              ),
                            if (_error != null)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 32),
                                  child: JmErrorState(
                                    message: _error!,
                                    onRetry: _refreshAll,
                                  ),
                                ),
                              )
                            else if (_items.isEmpty)
                              const SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.only(top: 40),
                                  child: JmEmptyState(title: '没有找到影片'),
                                ),
                              )
                            else
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  36,
                                ),
                                sliver: SliverGrid(
                                  gridDelegate: jmComicGridDelegate(
                                    maxCrossAxisExtent: 280,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 16,
                                    childAspectRatio: 0.72,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      if (index >= _items.length) {
                                        return const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        );
                                      }
                                      final movie = _items[index];
                                      return _MovieCard(
                                        movie: movie,
                                        onTap: () => _openMovie(
                                          movie,
                                          typeOverride: _type,
                                        ),
                                      );
                                    },
                                    childCount:
                                        _items.length + (_loadingMore ? 2 : 0),
                                  ),
                                ),
                              ),
                          ],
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

class _MovieHistorySection extends StatelessWidget {
  const _MovieHistorySection({
    required this.entries,
    required this.onOpen,
    required this.onRemove,
  });

  final List<JmVideoHistoryEntry> entries;
  final ValueChanged<JmVideoHistoryEntry> onOpen;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('jm-movie-history-section'),
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    '继续观看',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ),
                Text(
                  '${entries.length} 部',
                  style: const TextStyle(
                    color: JmColors.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 168,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final entry = entries[index];
                return _MovieHistoryCard(
                  entry: entry,
                  onTap: () => onOpen(entry),
                  onRemove: () => onRemove(entry.contentId),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MovieHistoryCard extends StatelessWidget {
  const _MovieHistoryCard({
    required this.entry,
    required this.onTap,
    required this.onRemove,
  });

  final JmVideoHistoryEntry entry;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final remaining = entry.duration - entry.position;
    final percent = (entry.progress * 100).round();
    return SizedBox(
      width: 228,
      child: Stack(
        children: [
          Positioned.fill(
            child: JmPressable(
              key: ValueKey('jm-movie-history-${entry.contentId}'),
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              semanticLabel: '继续观看 ${entry.title}，已看 $percent%',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          JmCoverImage(
                            url: entry.poster,
                            title: entry.title,
                            radius: 0,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0xA6000000)],
                                stops: [0.45, 1],
                              ),
                            ),
                          ),
                          const Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Color(0x99000000),
                                shape: BoxShape.circle,
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 9,
                            right: 9,
                            bottom: 9,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                minHeight: 3,
                                value: entry.progress,
                                color: JmColors.accent,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.28,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '已看 $percent% · 剩余 ${jmDurationLabel(remaining.inSeconds)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: JmColors.muted,
                      fontSize: 9.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: Material(
              color: Colors.black.withValues(alpha: 0.54),
              shape: const CircleBorder(),
              child: IconButton(
                key: ValueKey('jm-movie-history-remove-${entry.contentId}'),
                onPressed: onRemove,
                tooltip: '移除观看记录',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MovieCard extends StatelessWidget {
  const _MovieCard({required this.movie, required this.onTap});

  final JmMovieSummary movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      semanticLabel: movie.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                JmCoverImage(url: movie.photo, title: movie.title, radius: 16),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      movie.duration.isEmpty ? '影片' : movie.duration,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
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
            movie.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Text(
            '${movie.date.isEmpty ? 'JMora 影片' : movie.date}'
            '${movie.views > 0 ? ' · ${jmCount(movie.views)} 次观看' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: JmColors.muted, fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}
