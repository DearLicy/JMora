import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_widgets.dart';
import 'daily_sheet.dart';
import 'detail_page.dart';
import 'login_sheet.dart';

class JmLibraryPage extends StatefulWidget {
  const JmLibraryPage({
    super.key,
    this.standalone = false,
    this.initialTab = 0,
  });

  final bool standalone;
  final int initialTab;

  @override
  State<JmLibraryPage> createState() => _JmLibraryPageState();
}

class _JmLibraryPageState extends State<JmLibraryPage>
    with AutomaticKeepAliveClientMixin {
  late int _tab;
  List<JmComicSummary> _items = const [];
  List<JmFavoriteFolder> _folders = const [];
  String _folderId = '0';
  JmDailyData? _daily;
  bool _loading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 1);
    _load();
  }

  Future<void> _load() async {
    final controller = context.read<JmAppController>();
    final user = controller.user;
    if (user == null || !user.isLoggedIn) {
      setState(() {
        _loading = false;
        _items = const [];
        _daily = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = controller.api;
      if (_tab == 0) {
        try {
          _folders = await api.getFavoriteFolders();
        } catch (_) {
          _folders = const [];
        }
      }
      final results = await Future.wait<dynamic>([
        _tab == 0 ? api.getFavorites(folderId: _folderId) : api.getWatchList(),
        _daily == null ? api.getDaily(user.uid) : Future.value(_daily),
      ]);
      if (!mounted) return;
      setState(() {
        _items = (results[0] as JmPagedComics).items;
        _daily = results[1] as JmDailyData;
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
    final preferences = context.read<JmPreferencesController>();
    if (!preferences.preloadCovers) return;
    await preloadJmImages(
      context,
      _items.map((comic) => comic.coverUrl),
      limit: preferences.preloadLimit,
    );
  }

  void _switchTab(int tab) {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      _folderId = '0';
      _items = const [];
      _loading = true;
    });
    _load();
  }

  Future<void> _removeFavorite(JmComicSummary comic) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('取消收藏'),
        content: Text('将「${comic.displayTitle}」从收藏夹移除？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('保留'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('移除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final result = await context.read<JmAppController>().api.toggleFavorite(
        comic.id,
      );
      if (!mounted) return;
      if (!result.success || result.isFavorite) {
        showJmMessage(context, result.message, error: true);
        return;
      }
      setState(() {
        _items = _items
            .where((item) => item.id != comic.id)
            .toList(growable: false);
      });
      showJmMessage(context, result.message);
    } catch (error) {
      if (!mounted) return;
      showJmMessage(context, error.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final controller = context.watch<JmAppController>();
    final user = controller.user;
    if (user == null || !user.isLoggedIn) {
      return Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              JmEmptyState(
                icon: Icons.bookmark_border_rounded,
                title: '书架还没有登录',
                message: '登录后可查看收藏、追漫记录，并同步每日签到。',
                action: FilledButton(
                  onPressed: () async {
                    await showJmLoginSheet(context);
                    if (mounted) _load();
                  },
                  child: const Text('登录账号'),
                ),
              ),
              if (widget.standalone)
                Positioned(
                  left: 8,
                  top: 4,
                  child: IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: JmColors.accent,
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Row(
                    children: [
                      if (widget.standalone) ...[
                        IconButton(
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text('书架', style: theme.textTheme.headlineMedium),
                      const Spacer(),
                      Text(
                        '${user.username} 的收藏',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.45,
                          ),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 15, 20, 0),
                  child: _DailyEntry(
                    daily: _daily,
                    onTap: () async {
                      await showJmDailySheet(context);
                      await _load();
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Row(
                    children: [
                      JmTagChip(
                        text: '收藏',
                        active: _tab == 0,
                        onTap: () => _switchTab(0),
                      ),
                      const SizedBox(width: 8),
                      JmTagChip(
                        text: '追漫记录',
                        active: _tab == 1,
                        onTap: () => _switchTab(1),
                      ),
                    ],
                  ),
                ),
              ),
              if (_tab == 0 && _folders.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _folders.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 7),
                        itemBuilder: (context, index) {
                          final folder = _folders[index];
                          return JmTagChip(
                            text: folder.count > 0
                                ? '${folder.name} ${folder.count}'
                                : folder.name,
                            active: folder.id == _folderId,
                            onTap: () {
                              setState(() => _folderId = folder.id);
                              _load();
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),
              if (_loading)
                const SliverToBoxAdapter(
                  child: SizedBox(
                    height: 280,
                    child: JmLoading(label: '正在同步书架'),
                  ),
                )
              else if (_error != null)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 340,
                    child: JmErrorState(message: _error!, onRetry: _load),
                  ),
                )
              else if (_items.isEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 360,
                    child: JmEmptyState(
                      icon: _tab == 0
                          ? Icons.favorite_border_rounded
                          : Icons.history_rounded,
                      title: _tab == 0 ? '收藏夹还是空的' : '还没有阅读记录',
                      message: '遇到喜欢的作品时，点一下心形收藏。',
                      action: FilledButton(
                        onPressed: () => _switchTab(_tab == 0 ? 1 : 0),
                        child: Text(_tab == 0 ? '看看阅读记录' : '看看收藏'),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 44),
                  sliver: SliverGrid(
                    gridDelegate: jmComicGridDelegate(),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final comic = _items[index];
                      final tag = 'jm-library-$index-${comic.id}';
                      return JmComicCard(
                        comic: comic,
                        heroTag: tag,
                        onHover: () => controller.api.prefetchAlbum(comic.id),
                        onLongPress: _tab == 0
                            ? () => _removeFavorite(comic)
                            : null,
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => JmDetailPage(
                                id: comic.id,
                                summary: comic,
                                heroTag: tag,
                              ),
                            ),
                          );
                          if (mounted) _load();
                        },
                      );
                    }, childCount: _items.length),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyEntry extends StatelessWidget {
  const _DailyEntry({required this.daily, required this.onTap});

  final JmDailyData? daily;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    JmDailyCell? today;
    for (final cell in daily?.record ?? const <JmDailyCell>[]) {
      if (cell.day == now.day) today = cell;
    }
    final signed = today?.signed ?? false;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF42262A), Color(0xFF231C27)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: JmColors.accent.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  signed
                      ? Icons.check_rounded
                      : Icons.local_fire_department_rounded,
                  color: signed ? JmColors.mint : JmColors.accentSoft,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      signed ? '今天已经签到' : '今天还没签到',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      daily?.makeupAvailable == true
                          ? '补签剩余 ${daily!.makeupLimit - daily!.makeupUsed} 次'
                          : '每日签到可领取 JCoin 与 EXP',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white54),
            ],
          ),
        ),
      ),
    );
  }
}
