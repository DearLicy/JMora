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

class JmBonusPage extends StatefulWidget {
  const JmBonusPage({super.key});

  @override
  State<JmBonusPage> createState() => _JmBonusPageState();
}

class _JmBonusPageState extends State<JmBonusPage> {
  final _scroll = ScrollController();
  List<JmBonus> _items = const [];
  int _page = 0;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 520) {
      unawaited(_load());
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loadingMore) return;
    final next = reset ? 1 : _page + 1;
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
      final result = await context.read<JmAppController>().api.getBonuses(
        page: next,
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
        _page = next;
        _total = result.total;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _open(JmBonus bonus) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BonusDetailSheet(bonus: bonus),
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
            const Text('JM 一番赏'),
            Text('官方活动与游戏兑换入口', style: TextStyle(color: muted, fontSize: 10.5)),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1260,
          child: _loading
              ? const JmLoading(label: '正在整理一番赏')
              : _error != null && _items.isEmpty
              ? JmErrorState(
                  message: _error!,
                  onRetry: () => _load(reset: true),
                )
              : _items.isEmpty
              ? const JmEmptyState(title: '暂时没有一番赏活动')
              : JmRefreshIndicator(
                  color: JmColors.accent,
                  onRefresh: () => _load(reset: true),
                  child: CustomScrollView(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF4A252B), Color(0xFF211A26)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.card_giftcard_rounded,
                                    color: JmColors.gold,
                                    size: 27,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        '番赏与游戏福利',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        '抽取资格、JCoin 消耗和库存由官方接口决定；本客户端不绕过任何账号权限。',
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.62,
                                          ),
                                          fontSize: 10.5,
                                          height: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 42),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 380,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                childAspectRatio: 0.82,
                              ),
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final bonus = _items[index];
                            return _BonusCard(
                              bonus: bonus,
                              onTap: () => _open(bonus),
                            );
                          }, childCount: _items.length),
                        ),
                      ),
                      if (_loadingMore)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 30),
                            child: Center(child: CircularProgressIndicator()),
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

class _BonusCard extends StatelessWidget {
  const _BonusCard({required this.bonus, required this.onTap});

  final JmBonus bonus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  JmBrowserImage(
                    url: bonus.image,
                    fit: BoxFit.cover,
                    placeholder: ColoredBox(
                      color: theme.colorScheme.surfaceContainerHigh,
                    ),
                  ),
                  if (bonus.soldOut)
                    ColoredBox(
                      color: Colors.black.withValues(alpha: 0.56),
                      child: const Center(
                        child: Text(
                          '已抽完',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bonus.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    bonus.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: muted, fontSize: 10.5, height: 1.4),
                  ),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: bonus.progress,
                      minHeight: 5,
                      backgroundColor: theme.colorScheme.surfaceContainerHigh,
                      color: JmColors.gold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '已抽 ${bonus.claimed}',
                        style: TextStyle(color: muted, fontSize: 9.5),
                      ),
                      const Spacer(),
                      Text(
                        '剩余 ${bonus.remain}',
                        style: TextStyle(color: muted, fontSize: 9.5),
                      ),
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

class _BonusDetailSheet extends StatefulWidget {
  const _BonusDetailSheet({required this.bonus});

  final JmBonus bonus;

  @override
  State<_BonusDetailSheet> createState() => _BonusDetailSheetState();
}

class _BonusDetailSheetState extends State<_BonusDetailSheet> {
  JmBonusDetail? _detail;
  late JmBonus _bonus;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bonus = widget.bonus;
    _load();
  }

  Future<void> _load() async {
    try {
      final detail = await context.read<JmAppController>().api.getBonus(
        _bonus.id,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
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

  Future<void> _selectBonus(JmBonus bonus) async {
    if (bonus.id == _bonus.id) return;
    setState(() {
      _bonus = bonus;
      _detail = null;
      _loading = true;
      _error = null;
    });
    await _load();
  }

  Future<void> _openOfficial() async {
    final uri = Uri.tryParse(widget.bonus.href);
    if (uri == null || uri.scheme != 'https') return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final bonus = _detail?.item ?? _bonus;
    return FractionallySizedBox(
      heightFactor: 0.9,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (_loading)
            const SizedBox(height: 280, child: JmLoading(label: '正在读取活动'))
          else if (_error != null)
            SizedBox(
              height: 280,
              child: JmErrorState(message: _error!, onRetry: _load),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: JmBrowserImage(
                  url: bonus.image,
                  fit: BoxFit.cover,
                  placeholder: ColoredBox(
                    color: theme.colorScheme.surfaceContainerHigh,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              bonus.title,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w900,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              bonus.content,
              style: TextStyle(color: muted, fontSize: 12, height: 1.55),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _BonusStat(label: '单抽', value: '${bonus.cost} JCoin'),
                const SizedBox(width: 9),
                _BonusStat(label: '十连', value: '${bonus.tenCost} JCoin'),
                const SizedBox(width: 9),
                _BonusStat(label: '剩余', value: '${bonus.remain}'),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '活动时间',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${bonus.startAt}  ·  ${bonus.endAt}',
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: bonus.progress,
                      minHeight: 6,
                      backgroundColor: theme.colorScheme.surfaceContainerHigh,
                      color: JmColors.gold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: bonus.soldOut ? null : _openOfficial,
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(bonus.soldOut ? '活动已抽完' : '前往官方活动页'),
            ),
            if (_detail?.related.isNotEmpty == true) ...[
              const SizedBox(height: 26),
              const JmSectionHeader(title: '更多番赏', subtitle: '来自同一活动列表'),
              const SizedBox(height: 12),
              SizedBox(
                height: 185,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _detail!.related.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final item = _detail!.related[index];
                    return SizedBox(
                      width: 150,
                      child: _BonusCard(
                        bonus: item,
                        onTap: () => _selectBonus(item),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _BonusStat extends StatelessWidget {
  const _BonusStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                fontSize: 9.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
