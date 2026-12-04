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
  int _total = 0;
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
    if (_loading || _loadingMore) return;
    final nextPage = reset ? 1 : _page + 1;
    if (!reset && _items.isNotEmpty && _items.length >= _total && _total > 0) {
      return;
    }
    if (!reset && _tab == 1 && _items.length < 20) return;
    if (_tab == 0 && _query.isEmpty) return;
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final api = context.read<JmAppController>().api;
      final result = _tab == 0
          ? await api.search(_query, nextPage, order: _order, time: _time)
          : JmSearchResult(
              items: (await api.getLatest(nextPage)).items,
              total: 1000000,
              page: nextPage,
              query: '',
            );
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(
          result.items.where((item) => !_items.any((old) => old.id == item.id)),
        );
        _page = nextPage;
        _total = result.total;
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
    await _rememberQuery(tag);
    if (!mounted) return;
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
    setState(() {
      _loading = true;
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
      if (!mounted) return;
      setState(() {
        _items.addAll(items);
        _total = items.length;
        _loading = false;
      });
      if (items.isEmpty) showJmMessage(context, '随机推荐暂时不可用', error: true);
    } catch (error) {
      if (!mounted) return;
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
    if (tab == 1 || _query.isNotEmpty) _run(reset: true);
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
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final body = Column(
      children: [
        if (widget.standalone)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 0),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
                ),
                Text('搜索', style: theme.textTheme.titleLarge),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(
              children: [
                Text('探索', style: theme.textTheme.headlineMedium),
                const Spacer(),
                Text('JMora 目录', style: TextStyle(color: muted, fontSize: 11)),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: TextField(
            controller: _input,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: '搜索漫画、作者或 JM 车号',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                onPressed: _submit,
                icon: const Icon(
                  Icons.arrow_forward_rounded,
                  color: JmColors.accent,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              JmTagChip(
                text: '搜索',
                active: _tab == 0,
                onTap: () => _switchTab(0),
              ),
              const SizedBox(width: 8),
              JmTagChip(
                text: '最新上架',
                active: _tab == 1,
                onTap: () => _switchTab(1),
              ),
              const Spacer(),
              if (_total > 0)
                Text(
                  '$_total 个结果',
                  style: TextStyle(color: muted, fontSize: 11),
                ),
            ],
          ),
        ),
        if (_tab == 0)
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              children: [
                JmTagChip(
                  text: '最新',
                  active: _order == 'mr',
                  onTap: () => _setOrder('mr'),
                ),
                const SizedBox(width: 7),
                JmTagChip(
                  text: '浏览',
                  active: _order == 'mv',
                  onTap: () => _setOrder('mv'),
                ),
                const SizedBox(width: 7),
                JmTagChip(
                  text: '喜欢',
                  active: _order == 'tf',
                  onTap: () => _setOrder('tf'),
                ),
                const SizedBox(width: 7),
                JmTagChip(
                  text: '评分',
                  active: _order == 'tr',
                  onTap: () => _setOrder('tr'),
                ),
                const SizedBox(width: 13),
                JmTagChip(
                  text: '全部时间',
                  active: _time == 'a',
                  onTap: () => _setTime('a'),
                ),
                const SizedBox(width: 7),
                JmTagChip(
                  text: '今日',
                  active: _time == 't',
                  onTap: () => _setTime('t'),
                ),
                const SizedBox(width: 7),
                JmTagChip(
                  text: '本周',
                  active: _time == 'w',
                  onTap: () => _setTime('w'),
                ),
                const SizedBox(width: 7),
                JmTagChip(
                  text: '本月',
                  active: _time == 'm',
                  onTap: () => _setTime('m'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Expanded(child: _buildBody()),
      ],
    );
    return Scaffold(body: SafeArea(bottom: false, child: body));
  }

  Widget _buildBody() {
    if (_loading) return const JmLoading(label: '正在搜索');
    if (_error != null && _items.isEmpty) {
      return JmErrorState(message: _error!, onRetry: () => _run(reset: true));
    }
    if (_items.isEmpty) {
      if (_tab == 0 && _query.isEmpty) return _buildDiscovery();
      return JmEmptyState(
        icon: _tab == 0
            ? Icons.manage_search_rounded
            : Icons.new_releases_rounded,
        title: _tab == 0 ? '输入关键词开始搜索' : '还没有最新结果',
        message: _tab == 0 ? '支持标题、作者、标签和 JM 车号。' : '服务端返回后将显示在这里。',
        action: _tab == 1
            ? FilledButton(
                onPressed: () => _run(reset: true),
                child: const Text('刷新最新'),
              )
            : null,
      );
    }
    return JmRefreshIndicator(
      color: JmColors.accent,
      onRefresh: () => _run(reset: true),
      child: GridView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 44),
        itemCount:
            _items.length +
            (_loadingMore ||
                    (!context.read<JmPreferencesController>().infiniteScroll &&
                        _items.length < _total)
                ? 1
                : 0),
        gridDelegate: jmComicGridDelegate(),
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
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    if (_discoveryLoading) {
      return const JmLoading(label: '正在准备搜索建议');
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 44),
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF35252A), Color(0xFF1A191E)],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.casino_rounded,
                  color: JmColors.gold,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '不知道看什么？',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '让 JM 随机推荐一部作品',
                      style: TextStyle(color: Colors.white54, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: _randomRecommend,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                ),
                child: const Text('试试'),
              ),
            ],
          ),
        ),
        if (_history.isNotEmpty) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              const Text(
                '最近搜索',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              TextButton(
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove(JmPreferenceKeys.searchHistory);
                  if (mounted) setState(() => _history = const []);
                },
                child: const Text('清空'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: _history
                .map((tag) => JmTagChip(text: tag, onTap: () => _applyTag(tag)))
                .toList(growable: false),
          ),
        ],
        const SizedBox(height: 24),
        const Text(
          '热门标签',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text('来自 JM 搜索热词，点按直接搜索', style: TextStyle(color: muted, fontSize: 10)),
        const SizedBox(height: 11),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: _hotTags
              .map((tag) => JmTagChip(text: tag, onTap: () => _applyTag(tag)))
              .toList(growable: false),
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(17),
          ),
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
                style: TextStyle(color: muted, fontSize: 10.5, height: 1.55),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
