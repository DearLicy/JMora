import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';
import 'detail_page.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmSearchPage extends StatefulWidget {
  const JmSearchPage({
    super.key,
    this.standalone = false,
    this.initialQuery = '',
    this.initialTab = 0,
  });

  final bool standalone;
  final String initialQuery;
  final int initialTab;

  @override
  State<JmSearchPage> createState() => _JmSearchPageState();
}

class _JmSearchPageState extends State<JmSearchPage>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _input;
  final _scroll = ScrollController();
  final List<JmComicSummary> _items = [];
  int _tab = 0;
  int _page = 0;
  int _requestGeneration = 0;
  int _total = 0;
  bool _latestHasMore = false;
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  String _query = '';
  String _order = 'mr';
  String _time = 'a';
  List<String> _hotTags = const [];
  List<String> _history = const [];
  bool _discoveryLoading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _query = widget.initialQuery.trim();
    _input = TextEditingController(text: _query);
    _scroll.addListener(_onScroll);
    _loadDiscovery();
    if (_query.isNotEmpty) {
      _run(reset: true);
    } else if (_tab == 1) {
      _run(reset: true);
    }
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (!context.read<JmPreferencesController>().infiniteScroll) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 500) {
      _run();
    }
  }

  Future<void> _loadDiscovery() async {
    final api = context.read<JmAppController>().api;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(JmPreferenceKeys.searchHistory);
    var history = <String>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          history = decoded
              .map((item) => '$item')
              .where((item) => item.isNotEmpty)
              .toList();
        }
      } catch (_) {}
    }
    try {
      final hot = await api.getHotTags();
      if (mounted) {
        setState(() {
          _hotTags = hot;
          _history = history;
          _discoveryLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _history = history;
          _discoveryLoading = false;
        });
      }
    }
  }

  Future<void> _run({bool reset = false}) async {
    if (!reset && (_loading || _loadingMore)) return;
    // A new search or filter may supersede an unfinished response.
    final generation = reset ? ++_requestGeneration : _requestGeneration;
    final nextPage = reset ? 1 : _page + 1;
    if (!reset && _items.isNotEmpty && _items.length >= _total && _total > 0) {
      return;
    }
    if (!reset && _tab == 1 && !_latestHasMore) return;
    if (_tab == 0 && _query.isEmpty) {
      if (reset && (_loading || _loadingMore)) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
      return;
    }
    setState(() {
      if (reset) {
        _loading = true;
        _loadingMore = false;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final api = context.read<JmAppController>().api;
      final result = _tab == 0
          ? await api.search(_query, nextPage, order: _order, time: _time)
          : null;
      final newItems = result?.items ?? (await api.getLatest(nextPage)).items;
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(
          newItems.where((item) => !_items.any((old) => old.id == item.id)),
        );
        _page = nextPage;
        _total = result?.total ?? 0;
        // /latest reports only the size of the current page.
        if (result == null) _latestHasMore = newItems.isNotEmpty;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
      unawaited(_warmImages());
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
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

  void _submit() {
    final value = _input.text.trim();
    if (value.isEmpty) {
      showJmMessage(context, '输入漫画名、作者或车号', error: true);
      return;
    }
    _rememberQuery(value);
    setState(() {
      _query = value;
      _tab = 0;
      _page = 0;
      _total = 0;
      _items.clear();
    });
    _run(reset: true);
  }

  void _returnToSearchSuggestions() {
    _input.clear();
    setState(() {
      _requestGeneration++;
      _query = '';
      _page = 0;
      _total = 0;
      _items.clear();
      _loading = false;
      _loadingMore = false;
      _error = null;
    });
  }

  Future<void> _rememberQuery(String value) async {
    final next = <String>[
      value,
      ..._history.where((item) => item != value),
    ].take(12).toList(growable: false);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      JmPreferenceKeys.searchHistory,
      jsonEncode(next),
    );
    if (mounted) setState(() => _history = next);
  }

  Future<void> _applyTag(String tag) async {
    _input.text = tag;
    _input.selection = TextSelection.collapsed(offset: tag.length);
    unawaited(_rememberQuery(tag));
    setState(() {
      _query = tag;
      _tab = 0;
      _page = 0;
      _total = 0;
      _items.clear();
    });
    await _run(reset: true);
  }

  Future<void> _randomRecommend() async {
    final generation = ++_requestGeneration;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _items.clear();
      _query = '随机推荐';
      _tab = 0;
      _page = 1;
      _total = 1;
    });
    try {
      final items = await context
          .read<JmAppController>()
          .api
          .getRandomRecommend();
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _items.addAll(items);
        _total = items.length;
        _loading = false;
      });
      if (items.isEmpty) showJmMessage(context, '随机推荐暂时不可用', error: true);
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  void _switchTab(int tab) {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      _page = 0;
      _total = 0;
      _items.clear();
      _error = null;
    });
    _run(reset: true);
  }

  void _setOrder(String order) {
    if (_order == order) return;
    setState(() {
      _order = order;
      _page = 0;
      _total = 0;
      _items.clear();
    });
    if (_query.isNotEmpty) _run(reset: true);
  }

  void _setTime(String time) {
    if (_time == time) return;
    setState(() {
      _time = time;
      _page = 0;
      _total = 0;
      _items.clear();
    });
    if (_query.isNotEmpty) _run(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.5);
    final resultCountLabel = _tab == 1
        ? (_items.isEmpty ? null : '已加载 ${_items.length} 部作品')
        : (_total > 0 ? '$_total 个结果' : null);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            JmContentFrame(
              maxWidth: 1180,
              child: Column(
                children: [
                  JmPageHeader(
                    title: '搜索',
                    subtitle: _tab == 1 ? '浏览最近上架作品' : '按标题、作者、标签或 JM 号查找',
                    leading: widget.standalone
                        ? IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 19,
                            ),
                          )
                        : null,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: '搜索漫画、作者或 JM 车号',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: IconButton(
                          onPressed: _submit,
                          icon: const Icon(Icons.arrow_forward_rounded),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: JmSegmentedControl<int>(
                      selected: _tab,
                      onChanged: _switchTab,
                      compact: true,
                      segments: const [
                        JmSegment(
                          value: 0,
                          label: '关键词搜索',
                          icon: Icons.manage_search_rounded,
                        ),
                        JmSegment(
                          value: 1,
                          label: '最新上架',
                          icon: Icons.new_releases_outlined,
                        ),
                      ],
                    ),
                  ),
                  if (_tab == 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Column(
                        children: [
                          JmSegmentedControl<String>(
                            selected: _order,
                            onChanged: _setOrder,
                            compact: true,
                            segments: const [
                              JmSegment(value: 'mr', label: '最新'),
                              JmSegment(value: 'mv', label: '浏览'),
                              JmSegment(value: 'tf', label: '喜欢'),
                              JmSegment(value: 'tr', label: '评分'),
                            ],
                          ),
                          const SizedBox(height: 8),
                          JmSegmentedControl<String>(
                            selected: _time,
                            onChanged: _setTime,
                            compact: true,
                            segments: const [
                              JmSegment(value: 'a', label: '全部'),
                              JmSegment(value: 't', label: '今日'),
                              JmSegment(value: 'w', label: '本周'),
                              JmSegment(value: 'm', label: '本月'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  if (resultCountLabel != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          resultCountLabel,
                          style: TextStyle(color: muted, fontSize: 10.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: JmContentFrame(maxWidth: 1180, child: _buildBody()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const JmLoading(label: '正在搜索');
    if (_error != null && _items.isEmpty) {
      return JmErrorState(message: _error!, onRetry: () => _run(reset: true));
    }
    if (_items.isEmpty) {
      if (_tab == 0) {
        if (_query.isEmpty) return _buildDiscovery();
        return JmEmptyState(
          icon: Icons.manage_search_rounded,
          title: '没有找到作品',
          message: '试试更短的关键词，或将时间范围切换为「全部」。',
          action: OutlinedButton(
            onPressed: _returnToSearchSuggestions,
            child: const Text('返回搜索建议'),
          ),
        );
      }
      return JmEmptyState(
        icon: Icons.new_releases_rounded,
        title: '还没有最新结果',
        message: '服务端返回后将显示在这里。',
        action: FilledButton(
          onPressed: () => _run(reset: true),
          child: const Text('刷新最新'),
        ),
      );
    }
    final canLoadMore = _tab == 1 ? _latestHasMore : _items.length < _total;
    return JmRefreshIndicator(
      onRefresh: () => _run(reset: true),
      child: GridView.builder(
        controller: _scroll,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        itemCount:
            _items.length +
            (_loadingMore ||
                    (!context.read<JmPreferencesController>().infiniteScroll &&
                        canLoadMore)
                ? 1
                : 0),
        gridDelegate: jmComicGridDelegate(
          maxCrossAxisExtent: 218,
          mainAxisSpacing: 14,
          crossAxisSpacing: 12,
          childAspectRatio: 0.68,
        ),
        itemBuilder: (context, index) {
          if (index >= _items.length) {
            if (_loadingMore) {
              return const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: JmColors.accent,
                ),
              );
            }
            return Center(
              child: OutlinedButton(
                onPressed: () => _run(),
                child: const Text('加载更多'),
              ),
            );
          }
          final comic = _items[index];
          final tag = 'jm-search-$_tab-${comic.id}';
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

  Widget _buildDiscovery() {
    if (_discoveryLoading) {
      return const JmLoading(label: '正在准备搜索建议');
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
      children: [
        JmPanel(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: JmColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.casino_rounded,
                  color: JmColors.accent,
                  size: 23,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '不知道看什么？',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text('让 JM 随机推荐一部作品', style: TextStyle(fontSize: 10.5)),
                  ],
                ),
              ),
              JmPressable(
                onTap: _randomRecommend,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.jmOnSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '换一部',
                    style: TextStyle(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_history.isNotEmpty) ...[
          const SizedBox(height: 22),
          JmSectionHeading(
            title: '最近搜索',
            actionLabel: '清空',
            onAction: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove(JmPreferenceKeys.searchHistory);
              if (mounted) setState(() => _history = const []);
            },
          ),
          const SizedBox(height: 10),
          JmPanel(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _history
                  .map(
                    (tag) => JmTagChip(text: tag, onTap: () => _applyTag(tag)),
                  )
                  .toList(growable: false),
            ),
          ),
        ],
        const SizedBox(height: 22),
        const JmSectionHeading(title: '热门标签', subtitle: '来自 JM 搜索热词，点按直接搜索'),
        const SizedBox(height: 10),
        JmPanel(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _hotTags
                .map((tag) => JmTagChip(text: tag, onTap: () => _applyTag(tag)))
                .toList(growable: false),
          ),
        ),
        const SizedBox(height: 22),
        JmPanel(
          color: context.jmSurfaceMuted,
          border: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '搜索技巧',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 7),
              Text(
                '支持漫画名、作者、标签和 JM 号；也可以从分类页按更新时间、浏览量和评分筛选。',
                style: TextStyle(
                  color: context.jmMuted,
                  fontSize: 10.5,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
