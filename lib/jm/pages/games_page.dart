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
  JmGameCatalog? _catalog;
  String _category = '';
  bool _loading = true;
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
      final catalog = await context.read<JmAppController>().api.getGames(
        category: _category,
      );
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

  Future<void> _selectCategory(String slug) async {
    if (slug == _category) return;
    setState(() => _category = slug);
    await _load();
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
              ? JmErrorState(message: _error!, onRetry: _load)
              : catalog == null || catalog.items.isEmpty
              ? const JmEmptyState(title: '游戏库暂时没有内容')
              : JmRefreshIndicator(
                  color: JmColors.accent,
                  onRefresh: _load,
                  child: CustomScrollView(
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
                              game: game,
                              onTap: () => _open(game),
                            );
                          }, childCount: catalog.items.length),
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

class _GameCard extends StatelessWidget {
  const _GameCard({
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
        hoverScale: 1.008,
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
