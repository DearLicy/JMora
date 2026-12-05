import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_ui.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';
import '../widgets/jm_refresh_indicator.dart';
import 'community_pages.dart';
import 'login_sheet.dart';

class JmNovelsPage extends StatefulWidget {
  const JmNovelsPage({super.key, this.filter = ''});

  final String filter;

  @override
  State<JmNovelsPage> createState() => _JmNovelsPageState();
}

enum _NovelSection { discover, favorites }

const _novelSortOptions =
    <({String id, String label, String order, String time})>[
      (id: 'latest', label: '最新', order: 'mr', time: ''),
      (id: 'all', label: '全部', order: '', time: ''),
      (id: 'today', label: '今日', order: '', time: 't'),
      (id: 'week', label: '本周', order: '', time: 'w'),
      (id: 'month', label: '本月', order: '', time: 'm'),
      (id: 'views', label: '最多浏览', order: 'mv', time: ''),
      (id: 'chapters', label: '最多章节', order: 'mp', time: ''),
      (id: 'likes', label: '最多爱心', order: 'tf', time: ''),
    ];

class _JmNovelsPageState extends State<JmNovelsPage> {
  final _discoverScroll = ScrollController();
  final _favoriteScroll = ScrollController();
  final _search = TextEditingController();

  _NovelSection _section = _NovelSection.discover;
  List<JmNovelSummary> _items = const [];
  String _query = '';
  String _order = 'mr';
  String _time = '';
  int _page = 0;
  int _total = 0;
  int _discoverEpoch = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;
  String? _loadMoreError;

  List<JmNovelSummary> _favoriteItems = const [];
  List<JmFavoriteFolder> _favoriteFolders = const [];
  String _favoriteFolderId = '0';
  int _favoritePage = 0;
  int _favoriteTotal = 0;
  int _favoriteEpoch = 0;
  bool _favoritesLoading = false;
  bool _favoritesLoadingMore = false;
  bool _favoritesHasMore = false;
  bool _favoritesLoaded = false;
  String? _favoritesError;
  String? _favoritesLoadMoreError;

  @override
  void initState() {
    super.initState();
    _discoverScroll.addListener(_onDiscoverScroll);
    _favoriteScroll.addListener(_onFavoriteScroll);
    _loadDiscover(reset: true);
  }

  @override
  void dispose() {
    _discoverScroll
      ..removeListener(_onDiscoverScroll)
      ..dispose();
    _favoriteScroll
      ..removeListener(_onFavoriteScroll)
      ..dispose();
    _search.dispose();
    super.dispose();
  }

  void _onDiscoverScroll() {
    if (!_discoverScroll.hasClients ||
        _discoverScroll.position.extentAfter > 520) {
      return;
    }
    unawaited(_loadDiscover());
  }

  void _onFavoriteScroll() {
    if (!_favoriteScroll.hasClients ||
        _favoriteScroll.position.extentAfter > 520) {
      return;
    }
    unawaited(_loadFavorites());
  }

  Future<void> _loadDiscover({bool reset = false, bool manual = false}) async {
    if (!reset &&
        (_loading ||
            _loadingMore ||
            !_hasMore ||
            (!manual && _loadMoreError != null))) {
      return;
    }
    if (reset) {
      _discoverEpoch++;
    }
    final epoch = _discoverEpoch;
    final next = reset ? 1 : _page + 1;
    if (!reset && _total > 0 && _items.length >= _total) return;
    setState(() {
      if (reset) {
        _loading = true;
        _loadingMore = false;
        _error = null;
        _loadMoreError = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final api = context.read<JmAppController>().api;
      final result = _query.isEmpty
          ? await api.getNovels(
              page: next,
              filter: widget.filter,
              order: _order,
              time: _time,
            )
          : await api.searchNovels(_query, page: next);
      if (!mounted || epoch != _discoverEpoch) return;
      final incoming = result.items.where(
        (item) => reset || !_items.any((old) => old.id == item.id),
      );
      final merged = reset
          ? incoming.toList(growable: false)
          : [..._items, ...incoming];
      setState(() {
        _items = merged;
        _page = next;
        _total = result.total;
        _hasMore =
            result.items.isNotEmpty &&
            (result.total <= 0 || merged.length < result.total);
        _loading = false;
        _loadingMore = false;
        _loadMoreError = null;
      });
    } catch (error) {
      if (!mounted || epoch != _discoverEpoch) return;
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

  Future<void> _loadFavorites({bool reset = false, bool manual = false}) async {
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      if (!mounted) return;
      setState(() {
        _favoriteItems = const [];
        _favoriteFolders = const [];
        _favoriteFolderId = '0';
        _favoritePage = 0;
        _favoriteTotal = 0;
        _favoritesLoading = false;
        _favoritesLoadingMore = false;
        _favoritesHasMore = false;
        _favoritesLoaded = false;
        _favoritesError = null;
        _favoritesLoadMoreError = null;
      });
      return;
    }
    if (!reset &&
        (_favoritesLoading ||
            _favoritesLoadingMore ||
            !_favoritesHasMore ||
            (!manual && _favoritesLoadMoreError != null))) {
      return;
    }
    if (reset) {
      _favoriteEpoch++;
    }
    final epoch = _favoriteEpoch;
    final folderId = _favoriteFolderId;
    final next = reset ? 1 : _favoritePage + 1;
    if (!reset &&
        _favoriteTotal > 0 &&
        _favoriteItems.length >= _favoriteTotal) {
      return;
    }
    setState(() {
      if (reset) {
        _favoritesLoading = true;
        _favoritesLoadingMore = false;
        _favoritesError = null;
        _favoritesLoadMoreError = null;
      } else {
        _favoritesLoadingMore = true;
      }
    });
    try {
      final result = await controller.api.getNovelFavorites(
        page: next,
        folderId: folderId,
      );
      if (!mounted || epoch != _favoriteEpoch) return;
      if (folderId != '0' &&
          !result.folders.any((folder) => folder.id == folderId)) {
        setState(() {
          _favoriteFolderId = '0';
          _favoriteItems = const [];
          _favoritePage = 0;
          _favoriteTotal = 0;
          _favoritesHasMore = false;
          _favoritesLoaded = false;
          _favoritesLoading = false;
          _favoritesLoadingMore = false;
        });
        unawaited(_loadFavorites(reset: true));
        return;
      }
      final incoming = result.items.where(
        (item) => reset || !_favoriteItems.any((old) => old.id == item.id),
      );
      final merged = reset
          ? incoming.toList(growable: false)
          : [..._favoriteItems, ...incoming];
      setState(() {
        _favoriteItems = merged;
        _favoriteFolders = result.folders;
        _favoritePage = next;
        _favoriteTotal = result.total;
        _favoritesHasMore =
            result.items.isNotEmpty &&
            (result.total <= 0 || merged.length < result.total);
        _favoritesLoaded = true;
        _favoritesLoading = false;
        _favoritesLoadingMore = false;
        _favoritesLoadMoreError = null;
      });
    } catch (error) {
      if (!mounted || epoch != _favoriteEpoch) return;
      setState(() {
        _favoritesLoading = false;
        _favoritesLoadingMore = false;
        if (reset) {
          _favoritesError = error.toString();
        } else {
          _favoritesLoadMoreError = error.toString();
        }
      });
    }
  }

  void _switchSection(_NovelSection value) {
    if (_section == value) return;
    FocusScope.of(context).unfocus();
    setState(() => _section = value);
    if (value == _NovelSection.favorites &&
        context.read<JmAppController>().isLoggedIn &&
        !_favoritesLoaded &&
        !_favoritesLoading) {
      unawaited(_loadFavorites(reset: true));
    }
  }

  Future<void> _selectFavoriteFolder(String folderId) async {
    if (_favoriteFolderId == folderId) return;
    _favoriteEpoch++;
    setState(() {
      _favoriteFolderId = folderId;
      _favoriteItems = const [];
      _favoritePage = 0;
      _favoriteTotal = 0;
      _favoritesHasMore = false;
      _favoritesLoaded = false;
      _favoritesError = null;
      _favoritesLoadMoreError = null;
    });
    if (_favoriteScroll.hasClients) _favoriteScroll.jumpTo(0);
    await _loadFavorites(reset: true);
  }

  Future<void> _loginForFavorites() async {
    final loggedIn = await showJmLoginSheet(context);
    if (!mounted || !loggedIn) return;
    _favoriteEpoch++;
    setState(() {
      _favoriteItems = const [];
      _favoriteFolders = const [];
      _favoriteFolderId = '0';
      _favoritePage = 0;
      _favoriteTotal = 0;
      _favoritesHasMore = false;
      _favoritesLoaded = false;
      _favoritesError = null;
      _favoritesLoadMoreError = null;
    });
    await _loadFavorites(reset: true);
  }

  Future<void> _openFolderManager() async {
    if (!context.read<JmAppController>().isLoggedIn) {
      await _loginForFavorites();
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.72,
        child: _NovelFolderManagerSheet(
          folders: _favoriteFolders,
          onChanged: () => unawaited(_loadFavorites(reset: true)),
        ),
      ),
    );
  }

  Future<void> _open(JmNovelSummary novel) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => JmNovelDetailPage(novel: novel)),
    );
    if (mounted && _favoritesLoaded) {
      await _loadFavorites(reset: true);
    }
  }

  Future<void> _submitSearch() async {
    final query = _search.text.trim();
    if (query == _query) return;
    _discoverEpoch++;
    setState(() {
      _query = query;
      _items = const [];
      _page = 0;
      _total = 0;
      _hasMore = false;
      _error = null;
      _loadMoreError = null;
    });
    if (_discoverScroll.hasClients) _discoverScroll.jumpTo(0);
    await _loadDiscover(reset: true);
  }

  void _selectSort(
    ({String id, String label, String order, String time}) value,
  ) {
    if (_order == value.order && _time == value.time) return;
    _discoverEpoch++;
    setState(() {
      _order = value.order;
      _time = value.time;
      _items = const [];
      _page = 0;
      _total = 0;
      _hasMore = false;
      _error = null;
      _loadMoreError = null;
    });
    if (_discoverScroll.hasClients) _discoverScroll.jumpTo(0);
    unawaited(_loadDiscover(reset: true));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final controller = context.watch<JmAppController>();
    final showSections = widget.filter.isEmpty;
    final favoritesMode = showSections && _section == _NovelSection.favorites;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.filter.isNotEmpty
                  ? '作者：${widget.filter}'
                  : favoritesMode
                  ? '小说收藏'
                  : 'JM 小说',
            ),
            Text(
              favoritesMode ? '收藏夹、追更与跨设备阅读' : '漫画之外的另一条阅读线',
              style: TextStyle(color: muted, fontSize: 10.5),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1360,
          child: Column(
            children: [
              if (showSections)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                  child: JmSegmentedControl<_NovelSection>(
                    compact: true,
                    selected: _section,
                    segments: const [
                      JmSegment(
                        value: _NovelSection.discover,
                        label: '发现',
                        icon: Icons.explore_outlined,
                      ),
                      JmSegment(
                        value: _NovelSection.favorites,
                        label: '小说收藏',
                        icon: Icons.bookmarks_outlined,
                      ),
                    ],
                    onChanged: _switchSection,
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: _section.index,
                  children: [
                    _buildDiscover(),
                    _buildFavorites(controller.isLoggedIn),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDiscover() {
    return JmRefreshIndicator(
      color: JmColors.accent,
      onRefresh: () => _loadDiscover(reset: true),
      child: CustomScrollView(
        key: const ValueKey('jm-novel-discover-scroll'),
        controller: _discoverScroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: TextField(
                key: const ValueKey('jm-novel-search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submitSearch(),
                decoration: InputDecoration(
                  hintText: widget.filter.isEmpty
                      ? '搜索小说名或作者'
                      : '在 ${widget.filter} 的作品中搜索',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    onPressed: _submitSearch,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ),
              ),
            ),
          ),
          if (_query.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: _NovelSortStrip(
                  selectedOrder: _order,
                  selectedTime: _time,
                  onSelected: _selectSort,
                ),
              ),
            ),
          if (_loading && _items.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: true,
              child: JmLoading(label: '正在整理小说书架'),
            )
          else if (_error != null && _items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: true,
              child: JmErrorState(
                message: _error!,
                onRetry: () => _loadDiscover(reset: true),
              ),
            )
          else if (_items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: true,
              child: JmEmptyState(
                title: _query.isNotEmpty
                    ? '没有找到相关小说'
                    : (_order != 'mr' || _time.isNotEmpty)
                    ? '当前筛选没有小说'
                    : '小说区暂时没有内容',
                message: _query.isNotEmpty
                    ? '试试更短的关键词或作者名'
                    : (_order != 'mr' || _time.isNotEmpty)
                    ? '试试“全部”或“最新”'
                    : null,
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
                child: JmSectionHeader(
                  title: _query.isEmpty ? '连载与短篇' : '搜索结果',
                  subtitle: '共 $_total 部 · 章节权限由官方账号决定',
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 190,
                  mainAxisSpacing: 15,
                  crossAxisSpacing: 15,
                  childAspectRatio: 0.58,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final novel = _items[index];
                  return _NovelCard(
                    novel: novel,
                    onTap: () => unawaited(_open(novel)),
                  );
                }, childCount: _items.length),
              ),
            ),
            SliverToBoxAdapter(
              child: _NovelListFooter(
                loading: _loadingMore,
                error: _loadMoreError,
                hasMore: _hasMore,
                onLoadMore: () => unawaited(_loadDiscover(manual: true)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFavorites(bool loggedIn) {
    if (!loggedIn) {
      return CustomScrollView(
        key: const ValueKey('jm-novel-favorites-scroll'),
        controller: _favoriteScroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: true,
            child: JmEmptyState(
              icon: Icons.lock_outline_rounded,
              title: '登录后查看小说收藏',
              message: '收藏夹、最近阅读与跨设备进度会在这里同步。',
              action: FilledButton.icon(
                key: const ValueKey('jm-novel-login'),
                onPressed: _loginForFavorites,
                icon: const Icon(Icons.login_rounded),
                label: const Text('登录 JM 账号'),
              ),
            ),
          ),
        ],
      );
    }
    if (_favoritesLoading && _favoriteItems.isEmpty) {
      return const JmLoading(label: '正在整理小说收藏');
    }
    return JmRefreshIndicator(
      color: JmColors.accent,
      onRefresh: () => _loadFavorites(reset: true),
      child: CustomScrollView(
        key: const ValueKey('jm-novel-favorites-scroll'),
        controller: _favoriteScroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: JmSectionHeader(
                title: '我的小说收藏',
                subtitle: '共 $_favoriteTotal 部 · 按收藏时间排序',
                action: '管理',
                onAction: () => unawaited(_openFolderManager()),
              ),
            ),
          ),
          if (_favoriteFolders.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: _NovelFolderStrip(
                  folders: _favoriteFolders,
                  selectedFolderId: _favoriteFolderId,
                  onSelected: (id) => unawaited(_selectFavoriteFolder(id)),
                ),
              ),
            ),
          if (_favoritesError != null && _favoriteItems.isEmpty)
            SliverFillRemaining(
              hasScrollBody: true,
              child: JmErrorState(
                message: _favoritesError!,
                onRetry: () => _loadFavorites(reset: true),
              ),
            )
          else if (_favoriteItems.isEmpty)
            SliverFillRemaining(
              hasScrollBody: true,
              child: JmEmptyState(
                title: _favoriteFolderId == '0' ? '还没有收藏小说' : '这个收藏夹还没有小说',
                message: '在小说详情页收藏后，会出现在这里。',
              ),
            )
          else ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 190,
                  mainAxisSpacing: 15,
                  crossAxisSpacing: 15,
                  childAspectRatio: 0.58,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final novel = _favoriteItems[index];
                  return _NovelCard(
                    novel: novel,
                    onTap: () => unawaited(_open(novel)),
                  );
                }, childCount: _favoriteItems.length),
              ),
            ),
            SliverToBoxAdapter(
              child: _NovelListFooter(
                loading: _favoritesLoadingMore,
                error: _favoritesLoadMoreError,
                hasMore: _favoritesHasMore,
                onLoadMore: () => unawaited(_loadFavorites(manual: true)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NovelListFooter extends StatelessWidget {
  const _NovelListFooter({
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
        padding: EdgeInsets.symmetric(vertical: 22),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      );
    }
    if (error != null) {
      return Center(
        child: TextButton(
          onPressed: onLoadMore,
          child: const Text('加载失败，点此重试'),
        ),
      );
    }
    if (hasMore) {
      return Center(
        child: TextButton(onPressed: onLoadMore, child: const Text('加载更多')),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Text(
        '已经到底了',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
          fontSize: 10,
        ),
      ),
    );
  }
}

class _NovelFolderManagerSheet extends StatefulWidget {
  const _NovelFolderManagerSheet({
    required this.folders,
    required this.onChanged,
  });

  final List<JmFavoriteFolder> folders;
  final VoidCallback onChanged;

  @override
  State<_NovelFolderManagerSheet> createState() =>
      _NovelFolderManagerSheetState();
}

class _NovelFolderManagerSheetState extends State<_NovelFolderManagerSheet> {
  late List<JmFavoriteFolder> _folders = List.of(widget.folders);
  bool _busy = false;

  Future<String?> _askFolderName(String title, {String initial = ''}) async {
    return showDialog<String>(
      context: context,
      builder: (_) => _FolderNameDialog(title: title, initial: initial),
    );
  }

  Future<bool> _confirmDelete(JmFavoriteFolder folder) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('删除小说收藏夹？'),
            content: Text('将删除「${folder.name}」。收藏内容以官方服务器处理结果为准，此操作无法在客户端撤销。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('取消'),
              ),
              FilledButton(
                key: const ValueKey('jm-folder-delete-confirm'),
                style: FilledButton.styleFrom(
                  backgroundColor: JmColors.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('删除'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _createFolder() async {
    final name = await _askFolderName('新建小说收藏夹');
    if (!mounted || name == null) return;
    await _mutate(
      type: 'add',
      folderName: name,
      successMessage: '已创建收藏夹「$name」',
    );
  }

  Future<void> _renameFolder(JmFavoriteFolder folder) async {
    final name = await _askFolderName('重命名收藏夹', initial: folder.name);
    if (!mounted || name == null || name == folder.name) return;
    await _mutate(
      type: 'edit',
      folderId: folder.id,
      folderName: name,
      successMessage: '收藏夹已重命名',
    );
  }

  Future<void> _deleteFolder(JmFavoriteFolder folder) async {
    if (!await _confirmDelete(folder) || !mounted) return;
    await _mutate(
      type: 'del',
      folderId: folder.id,
      folderName: folder.name,
      successMessage: '收藏夹已删除',
    );
  }

  Future<void> _mutate({
    required String type,
    required String folderName,
    required String successMessage,
    String folderId = '',
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final api = context.read<JmAppController>().api;
      final result = await api.editNovelFavoriteFolder(
        type: type,
        folderId: folderId,
        folderName: folderName,
      );
      if (!result.success) {
        if (mounted) showJmMessage(context, result.message, error: true);
        return;
      }
      try {
        final page = await api.getNovelFavorites(page: 1);
        if (!mounted) return;
        setState(() => _folders = page.folders);
        widget.onChanged();
        showJmMessage(context, successMessage);
      } catch (_) {
        if (!mounted) return;
        widget.onChanged();
        showJmMessage(context, '操作已提交，但收藏夹列表刷新失败，请重新打开', error: true);
      }
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.46);
    return JmContentFrame(
      maxWidth: 680,
      child: SafeArea(
        top: false,
        child: Column(
          key: const ValueKey('jm-novel-folder-manager'),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 10, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '管理小说收藏夹',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('jm-novel-folder-add'),
                  onPressed: _busy ? null : _createFolder,
                  icon: const Icon(Icons.create_new_folder_outlined),
                  label: const Text('新建收藏夹'),
                ),
              ),
            ),
            if (_busy) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: _folders.isEmpty
                  ? const JmEmptyState(
                      icon: Icons.folder_off_outlined,
                      title: '还没有自定义收藏夹',
                      message: '新建收藏夹后，可在小说收藏页按主题筛选。',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: _folders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final folder = _folders[index];
                        return Container(
                          key: ValueKey('jm-novel-folder-row-${folder.id}'),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: JmColors.accent.withValues(
                                alpha: 0.1,
                              ),
                              child: const Icon(
                                Icons.folder_rounded,
                                color: JmColors.accent,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              folder.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${jmCount(folder.count)} 部小说',
                              style: TextStyle(color: muted, fontSize: 10.5),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  key: ValueKey(
                                    'jm-novel-folder-rename-${folder.id}',
                                  ),
                                  tooltip: '重命名',
                                  onPressed: _busy
                                      ? null
                                      : () => _renameFolder(folder),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 19,
                                  ),
                                ),
                                IconButton(
                                  key: ValueKey(
                                    'jm-novel-folder-delete-${folder.id}',
                                  ),
                                  tooltip: '删除',
                                  onPressed: _busy
                                      ? null
                                      : () => _deleteFolder(folder),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: JmColors.accentSoft,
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
        ),
      ),
    );
  }
}

class _FolderNameDialog extends StatefulWidget {
  const _FolderNameDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<_FolderNameDialog> createState() => _FolderNameDialogState();
}

class _FolderNameDialogState extends State<_FolderNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = '请输入收藏夹名称');
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey('jm-folder-name-input'),
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: '收藏夹名称',
          hintText: '例如：剧情小说',
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('jm-folder-name-confirm'),
          onPressed: _submit,
          child: const Text('确认'),
        ),
      ],
    );
  }
}

class _NovelSortStrip extends StatelessWidget {
  const _NovelSortStrip({
    required this.selectedOrder,
    required this.selectedTime,
    required this.onSelected,
  });

  final String selectedOrder;
  final String selectedTime;
  final ValueChanged<({String id, String label, String order, String time})>
  onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 36,
      child: ListView.separated(
        key: const ValueKey('jm-novel-sort-strip'),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: _novelSortOptions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = _novelSortOptions[index];
          final selected =
              option.order == selectedOrder && option.time == selectedTime;
          return JmPressable(
            key: ValueKey('jm-novel-sort-${option.id}'),
            onTap: () => onSelected(option),
            borderRadius: BorderRadius.circular(12),
            semanticLabel: option.label,
            pressedOpacity: 0.76,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              decoration: BoxDecoration(
                color: selected
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                option.label,
                style: TextStyle(
                  color: selected
                      ? theme.colorScheme.surface
                      : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NovelFolderStrip extends StatelessWidget {
  const _NovelFolderStrip({
    required this.folders,
    required this.selectedFolderId,
    required this.onSelected,
  });

  final List<JmFavoriteFolder> folders;
  final String selectedFolderId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final entries = <({String id, String name, int count})>[
      (id: '0', name: '全部收藏', count: 0),
      for (final folder in folders)
        (id: folder.id, name: folder.name, count: folder.count),
    ];
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final entry = entries[index];
          final selected = entry.id == selectedFolderId;
          return JmPressable(
            key: ValueKey('jm-novel-folder-${entry.id}'),
            onTap: () => onSelected(entry.id),
            borderRadius: BorderRadius.circular(12),
            semanticLabel: entry.name,
            pressedOpacity: 0.76,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: selected
                    ? Theme.of(context).colorScheme.onSurface
                    : Theme.of(context).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? Icons.folder_rounded : Icons.folder_outlined,
                    size: 15,
                    color: selected
                        ? Theme.of(context).colorScheme.surface
                        : Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.48),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    entry.name,
                    style: TextStyle(
                      color: selected
                          ? Theme.of(context).colorScheme.surface
                          : Theme.of(context).colorScheme.onSurface,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (entry.count > 0) ...[
                    const SizedBox(width: 6),
                    Text(
                      jmCount(entry.count),
                      style: TextStyle(
                        color: selected
                            ? Theme.of(
                                context,
                              ).colorScheme.surface.withValues(alpha: 0.72)
                            : Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.4),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NovelCard extends StatelessWidget {
  const _NovelCard({required this.novel, required this.onTap});

  final JmNovelSummary novel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.46);
    return JmPressable(
      key: ValueKey('jm-novel-card-${novel.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  JmBrowserImage(
                    url: novel.cover,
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
                        colors: [Colors.transparent, Color(0xD9000000)],
                        stops: [0.54, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Text(
                      novel.lastChapterTitle.isEmpty
                          ? '开始阅读'
                          : novel.lastChapterTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 9.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            novel.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            novel.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class JmNovelDetailPage extends StatefulWidget {
  const JmNovelDetailPage({super.key, required this.novel});

  final JmNovelSummary novel;

  @override
  State<JmNovelDetailPage> createState() => _JmNovelDetailPageState();
}

class _JmNovelDetailPageState extends State<JmNovelDetailPage> {
  JmNovelDetail? _detail;
  bool _loading = true;
  bool _liked = false;
  int _likeCount = 0;
  bool _likeBusy = false;
  bool _favorite = false;
  bool _favoriteBusy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await context.read<JmAppController>().api.getNovel(
        widget.novel.id,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _liked = detail.liked;
        _likeCount = detail.likes;
        _favorite = detail.isFavorite;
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

  Future<JmAppController?> _loginAndRefreshDetail() async {
    final controller = context.read<JmAppController>();
    if (controller.isLoggedIn) return controller;
    final loggedIn = await showJmLoginSheet(context);
    if (!mounted || !loggedIn) return null;
    try {
      final refreshed = await controller.api.getNovel(widget.novel.id);
      if (!mounted) return null;
      setState(() {
        _detail = refreshed;
        _liked = refreshed.liked;
        _likeCount = refreshed.likes;
        _favorite = refreshed.isFavorite;
      });
      return controller;
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
      return null;
    }
  }

  Future<void> _toggleFavorite() async {
    if (_favoriteBusy) return;
    final controller = context.read<JmAppController>();
    final wasLoggedIn = controller.isLoggedIn;
    final authenticated = await _loginAndRefreshDetail();
    if (!mounted || authenticated == null) return;
    if (!wasLoggedIn && _favorite) {
      showJmMessage(context, '这本小说已在收藏夹');
      return;
    }
    setState(() => _favoriteBusy = true);
    try {
      final result = await authenticated.api.toggleNovelFavorite(
        widget.novel.id,
      );
      if (!mounted) return;
      setState(() => _favorite = result.isFavorite);
      showJmMessage(context, result.message, error: !result.success);
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _favoriteBusy = false);
    }
  }

  Future<void> _toggleLike() async {
    if (_likeBusy) return;
    final controller = context.read<JmAppController>();
    final wasLoggedIn = controller.isLoggedIn;
    final authenticated = await _loginAndRefreshDetail();
    if (!mounted || authenticated == null) return;
    if (!wasLoggedIn && _liked) {
      showJmMessage(context, '你已点赞这本小说');
      return;
    }
    setState(() => _likeBusy = true);
    try {
      final success = await authenticated.api.toggleLike(widget.novel.id);
      if (!mounted) return;
      if (!success) {
        showJmMessage(context, '点赞失败，请稍后重试', error: true);
        return;
      }
      setState(() {
        _liked = !_liked;
        _likeCount = (_likeCount + (_liked ? 1 : -1)).clamp(0, 1 << 31);
      });
      showJmMessage(context, _liked ? '已点赞' : '已取消点赞');
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _likeBusy = false);
    }
  }

  void _read(int index) {
    final detail = _detail;
    if (detail == null) return;
    final chapter = detail.chapters[index];
    if (chapter.locked) {
      showJmMessage(context, '该章节需要登录或由官方账号购买后阅读', error: true);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            JmNovelReaderPage(novel: detail, initialChapterIndex: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    if (_loading) {
      return const Scaffold(
        body: SafeArea(child: JmLoading(label: '正在打开小说')),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: JmErrorState(message: _error!, onRetry: _load),
      );
    }
    final detail = _detail!;
    final firstChapter = detail.chapters.isEmpty ? -1 : 0;
    return Scaffold(
      appBar: AppBar(title: const Text('小说详情')),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1120,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 46),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: SizedBox(
                      width: 158,
                      height: 214,
                      child: JmBrowserImage(
                        url: detail.cover,
                        fit: BoxFit.cover,
                        placeholder: ColoredBox(
                          color: theme.colorScheme.surfaceContainerHigh,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detail.title,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1.2,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          detail.author,
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            _NovelMeta(
                              icon: Icons.visibility_outlined,
                              text: '${detail.views}',
                            ),
                            _NovelMeta(
                              icon: Icons.favorite_border_rounded,
                              text: '${detail.likes}',
                            ),
                            if (detail.status.isNotEmpty)
                              _NovelMeta(
                                icon: Icons.schedule_rounded,
                                text: detail.status == 'Ongoing'
                                    ? '连载中'
                                    : '已完结',
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: firstChapter < 0
                          ? null
                          : () => _read(firstChapter),
                      icon: const Icon(Icons.auto_stories_rounded),
                      label: const Text('开始阅读'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    key: const ValueKey('jm-novel-favorite'),
                    onPressed: _favoriteBusy ? null : _toggleFavorite,
                    icon: _favoriteBusy
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _favorite
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                          ),
                    label: Text(_favorite ? '已收藏' : '收藏'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('jm-novel-like'),
                      onPressed: _likeBusy ? null : _toggleLike,
                      icon: _likeBusy
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _liked
                                  ? Icons.thumb_up_rounded
                                  : Icons.thumb_up_outlined,
                            ),
                      label: Text('点赞 $_likeCount'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('jm-novel-comments'),
                      onPressed: () => showJmCommentsSheet(
                        context,
                        albumId: '',
                        novelId: detail.id,
                      ),
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                      label: Text('评论 ${detail.commentCount}'),
                    ),
                  ),
                ],
              ),
              if (detail.plainDescription.isNotEmpty) ...[
                const SizedBox(height: 26),
                const Text(
                  '简介',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  detail.plainDescription,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.75,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
                  ),
                ),
              ],
              if (detail.tags.isNotEmpty) ...[
                const SizedBox(height: 18),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: detail.tags
                      .map((tag) => JmTagChip(text: tag))
                      .toList(growable: false),
                ),
              ],
              const SizedBox(height: 26),
              JmSectionHeader(
                title: '章节',
                subtitle: '共 ${detail.chapters.length} 章 · 权限由官方账号决定',
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: List.generate(detail.chapters.length, (index) {
                    final chapter = detail.chapters[index];
                    return ListTile(
                      dense: true,
                      onTap: () => _read(index),
                      leading: CircleAvatar(
                        radius: 15,
                        backgroundColor: chapter.locked
                            ? theme.colorScheme.surfaceContainerHigh
                            : JmColors.accent.withValues(alpha: 0.12),
                        child: Icon(
                          chapter.locked
                              ? Icons.lock_outline_rounded
                              : Icons.menu_book_rounded,
                          size: 16,
                          color: chapter.locked ? muted : JmColors.accent,
                        ),
                      ),
                      title: Text(
                        chapter.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: chapter.isNew
                          ? const Text(
                              'NEW',
                              style: TextStyle(
                                color: JmColors.accent,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : const Icon(Icons.chevron_right_rounded, size: 18),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NovelMeta extends StatelessWidget {
  const _NovelMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.48);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: muted, size: 13),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(color: muted, fontSize: 10)),
        ],
      ),
    );
  }
}

class JmNovelReaderPage extends StatefulWidget {
  const JmNovelReaderPage({
    super.key,
    required this.novel,
    required this.initialChapterIndex,
  });

  final JmNovelDetail novel;
  final int initialChapterIndex;

  @override
  State<JmNovelReaderPage> createState() => _JmNovelReaderPageState();
}

class _JmNovelReaderPageState extends State<JmNovelReaderPage> {
  late int _index = widget.initialChapterIndex;
  JmNovelChapterContent? _content;
  bool _loading = true;
  String? _error;
  double _fontSize = 17;
  bool _dark = false;

  @override
  void initState() {
    super.initState();
    _dark = context.read<JmThemeController>().isDark;
    _load();
  }

  Future<void> _load() async {
    final chapters = widget.novel.chapters;
    if (chapters.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final content = await context.read<JmAppController>().api.getNovelChapter(
        novelId: widget.novel.id,
        chapterId: chapters[_index].id,
      );
      if (!mounted) return;
      setState(() {
        _content = content;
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

  Future<void> _switchChapter(int next) async {
    final chapters = widget.novel.chapters;
    if (next < 0 || next >= chapters.length) return;
    if (chapters[next].locked) {
      showJmMessage(context, '该章节需要官方账号权限', error: true);
      return;
    }
    setState(() => _index = next);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final background = _dark
        ? const Color(0xFF101012)
        : const Color(0xFFF7F4EF);
    final foreground = _dark
        ? const Color(0xFFE9E6DF)
        : const Color(0xFF292522);
    final chapter = widget.novel.chapters.isEmpty
        ? null
        : widget.novel.chapters[_index];
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: foreground,
                      size: 19,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          widget.novel.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          chapter?.title ?? '',
                          style: TextStyle(
                            color: foreground.withValues(alpha: 0.45),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _dark = !_dark),
                    icon: Icon(
                      _dark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      color: foreground,
                      size: 19,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _showFontSheet(),
                    icon: Icon(
                      Icons.text_fields_rounded,
                      color: foreground,
                      size: 19,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const JmLoading(label: '正在载入章节')
                  : _error != null
                  ? JmErrorState(message: _error!, onRetry: _load)
                  : _content == null || _content!.plainText.isEmpty
                  ? const JmEmptyState(title: '这一章暂时没有内容')
                  : SelectionArea(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 100),
                        children: [
                          Text(
                            _content!.title,
                            style: TextStyle(
                              color: foreground,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 18),
                          for (final paragraph
                              in _content!.plainText
                                  .split(RegExp(r'\n{2,}'))
                                  .map((item) => item.trim())
                                  .where((item) => item.isNotEmpty))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Text(
                                paragraph,
                                style: TextStyle(
                                  color: foreground.withValues(alpha: 0.88),
                                  fontSize: _fontSize,
                                  height: 1.9,
                                  letterSpacing: 0.2,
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
      bottomSheet: _loading
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                decoration: BoxDecoration(
                  color: background.withValues(alpha: 0.96),
                  border: Border(
                    top: BorderSide(color: foreground.withValues(alpha: 0.08)),
                  ),
                ),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: _index > 0
                          ? () => _switchChapter(_index - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded, size: 18),
                      label: const Text('上一章'),
                    ),
                    const Spacer(),
                    Text(
                      '${_index + 1} / ${widget.novel.chapters.length}',
                      style: TextStyle(
                        color: foreground.withValues(alpha: 0.45),
                        fontSize: 10.5,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _index + 1 < widget.novel.chapters.length
                          ? () => _switchChapter(_index + 1)
                          : null,
                      label: const Text('下一章'),
                      icon: const Icon(Icons.chevron_right_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _showFontSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '文字大小',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('A', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Slider(
                      value: _fontSize,
                      min: 14,
                      max: 24,
                      divisions: 10,
                      onChanged: (value) {
                        setState(() => _fontSize = value);
                        setSheetState(() {});
                      },
                    ),
                  ),
                  const Text(
                    'A',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
