import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/jm_api.dart';
import '../layout/jm_layout.dart';
import '../models/jm_movie_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';
import 'movie_detail_page.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmMoviesPage extends StatefulWidget {
  const JmMoviesPage({super.key});

  @override
  State<JmMoviesPage> createState() => _JmMoviesPageState();
}

class _JmMoviesPageState extends State<JmMoviesPage> {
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
  int _page = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLow,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  const Text(
                    '影片',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _loading ? null : _load,
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: '刷新影片',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: _MoviesTabs(
                types: _types,
                selected: _type,
                onSelected: _selectType,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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
                  filled: true,
                  fillColor: theme.colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? JmErrorState(message: _error!, onRetry: _load)
                  : _items.isEmpty
                  ? const JmEmptyState(title: '没有找到影片')
                  : JmRefreshIndicator(
                      color: JmColors.accent,
                      onRefresh: _load,
                      child: GridView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
                        gridDelegate: jmComicGridDelegate(
                          maxCrossAxisExtent: 280,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.72,
                        ),
                        itemCount: _items.length + (_loadingMore ? 2 : 0),
                        itemBuilder: (context, index) {
                          if (index >= _items.length) {
                            return const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            );
                          }
                          final movie = _items[index];
                          return _MovieCard(
                            movie: movie,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => JmMovieDetailPage(
                                  id: movie.id,
                                  videoType: movie.videoType.isEmpty
                                      ? _type
                                      : movie.videoType,
                                  summary: movie,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoviesTabs extends StatelessWidget {
  const _MoviesTabs({
    required this.types,
    required this.selected,
    required this.onSelected,
  });

  final List<(String, String, IconData)> types;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Row(
      children: List.generate(types.length, (index) {
        final type = types[index];
        final active = selected == type.$1;
        return Expanded(
          child: Semantics(
            selected: active,
            button: true,
            label: type.$2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelected(type.$1),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      style: TextStyle(
                        color: active
                            ? onSurface
                            : onSurface.withValues(alpha: 0.35),
                        fontSize: active ? 18 : 15,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                        letterSpacing: active ? -0.35 : -0.1,
                      ),
                      child: Text(type.$2),
                    ),
                    const SizedBox(height: 7),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      width: active ? 22 : 0,
                      height: 3,
                      decoration: BoxDecoration(
                        color: onSurface,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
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
