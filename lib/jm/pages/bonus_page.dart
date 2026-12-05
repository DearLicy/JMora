import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'login_sheet.dart';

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
    if (mounted) await _load(reset: true);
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
  bool _drawing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bonus = widget.bonus;
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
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

  Future<void> _draw(int times) async {
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      await showJmLoginSheet(context);
      if (mounted) await _load();
      return;
    }
    final bonus = _detail?.item ?? _bonus;
    final user = controller.user;
    final cost = times == 1 ? bonus.cost : bonus.tenCost;
    if (user == null) return;
    if (bonus.soldOut || bonus.remain < times) {
      showJmMessage(context, '活动剩余数量不足', error: true);
      return;
    }
    if (user.coin < cost) {
      showJmMessage(context, 'JCoin 不足，当前只有 ${user.coin} JCoin', error: true);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(times == 1 ? '确认单抽？' : '确认十连？'),
        content: Text(
          '将消耗 $cost JCoin 抽取 ${times == 1 ? '1 次' : '10 次'}「${bonus.title}」。\n抽取结果由官方服务器决定，无法撤销。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const ValueKey('jm-bonus-draw-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('确认抽取'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _drawing = true);
    JmBonusDrawResult? result;
    try {
      result = await controller.api.drawBonus(id: bonus.id, times: times);
      if (!mounted) return;
      final currentUser = controller.user;
      if (currentUser != null) {
        final nextCoin =
            result.coin ?? (currentUser.coin - cost).clamp(0, 1 << 31).toInt();
        await controller.replaceUser(
          currentUser.copyWith(coin: nextCoin.clamp(0, 1 << 31).toInt()),
        );
      }
      await _load();
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _drawing = false);
    }
    if (result != null && mounted) {
      await _showDrawResult(result);
    }
  }

  Future<void> _showDrawResult(JmBonusDrawResult result) {
    final serials = result.serials;
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('jm-bonus-draw-result'),
        title: const Text('抽取结果'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (serials.isEmpty)
                const Text('服务器未返回序号，请查看官方抽取记录。')
              else ...[
                Text(
                  '获得 ${serials.length} 个序号',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                for (final serial in serials)
                  SelectableText(
                    serial,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
              ],
              if (result.remain != null) ...[
                const SizedBox(height: 12),
                Text(
                  '活动剩余 ${result.remain}',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
              if (result.coin != null) ...[
                const SizedBox(height: 4),
                Text(
                  '账号余额 ${result.coin} JCoin',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (serials.isNotEmpty)
            TextButton(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: serials.join('\n')),
                );
                if (mounted) showJmMessage(context, '序号已复制');
              },
              child: const Text('复制序号'),
            ),
          FilledButton(
            key: const ValueKey('jm-bonus-result-close'),
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('完成'),
          ),
        ],
      ),
    );
  }

  Future<void> _openOfficial() async {
    final uri = Uri.tryParse(_bonus.href);
    if (uri == null || uri.scheme != 'https') return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final bonus = _detail?.item ?? _bonus;
    final controller = context.watch<JmAppController>();
    final loggedIn = controller.isLoggedIn;
    final coin = controller.user?.coin ?? 0;
    final canPaySingle = !loggedIn || coin >= bonus.cost;
    final canPayTen = !loggedIn || coin >= bonus.tenCost;
    return FractionallySizedBox(
      heightFactor: 0.9,
      child: Stack(
        children: [
          ListView(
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('jm-bonus-draw-single'),
                        onPressed: _drawing || bonus.soldOut || !canPaySingle
                            ? null
                            : () => unawaited(_draw(1)),
                        icon: const Icon(Icons.casino_outlined, size: 18),
                        label: Text(loggedIn ? '单抽 · ${bonus.cost}' : '登录后单抽'),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: FilledButton.icon(
                        key: const ValueKey('jm-bonus-draw-ten'),
                        onPressed:
                            _drawing ||
                                bonus.soldOut ||
                                bonus.remain < 10 ||
                                !canPayTen
                            ? null
                            : () => unawaited(_draw(10)),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: Text(
                          loggedIn ? '十连 · ${bonus.tenCost}' : '登录后十连',
                        ),
                      ),
                    ),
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
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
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
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHigh,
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
          if (_drawing)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.58),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(strokeWidth: 2.2),
                        SizedBox(height: 12),
                        Text('正在抽取，请稍候'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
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
