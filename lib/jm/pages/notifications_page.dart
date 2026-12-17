import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';
import 'login_sheet.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmNotificationsPage extends StatefulWidget {
  const JmNotificationsPage({super.key});

  @override
  State<JmNotificationsPage> createState() => _JmNotificationsPageState();
}

class _JmNotificationsPageState extends State<JmNotificationsPage> {
  final _scroll = ScrollController();
  List<JmNotificationItem> _items = const [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 1;
  int _total = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loading || _loadingMore || !_hasMore || !_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 420) {
      _loadMore();
    }
  }

  Future<void> _load() async {
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await controller.api.getNotifications(page: _page);
      if (!mounted) return;
      setState(() {
        _items = _page == 1
            ? page.items
            : [
                ..._items,
                ...page.items.where(
                  (item) => !_items.any((old) => old.id == item.id),
                ),
              ];
        _total = page.total;
        _hasMore = page.total > 0
            ? _items.length < page.total
            : page.items.length >= 10;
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

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    _page += 1;
    await _load();
  }

  Future<void> _refresh() async {
    setState(() {
      _page = 1;
      _total = 0;
      _hasMore = true;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAppController>();
    return Scaffold(
      body: SafeArea(
        child: JmContentFrame(
          maxWidth: 940,
          child: Column(
            children: [
              JmPageHeader(
                title: '站内通知',
                subtitle: _total > 0 ? '共 $_total 条 · 按时间倒序' : '收藏更新、互动与系统提醒',
                leading: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
                ),
                actions: [
                  if (controller.isLoggedIn)
                    JmRoundIconButton(
                      icon: Icons.refresh_rounded,
                      semanticLabel: '刷新通知',
                      onTap: _loading ? () {} : _refresh,
                    ),
                ],
              ),
              Expanded(
                child: !controller.isLoggedIn
                    ? JmEmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: '登录后查看通知',
                        message: '收藏更新、系统公告和站内提醒会集中在这里。',
                        action: FilledButton(
                          onPressed: () async {
                            await showJmLoginSheet(context);
                            if (mounted) _refresh();
                          },
                          child: const Text('登录账号'),
                        ),
                      )
                    : _loading
                    ? const JmLoading(label: '正在读取通知')
                    : _error != null
                    ? JmErrorState(message: _error!, onRetry: _refresh)
                    : _items.isEmpty
                    ? JmEmptyState(
                        icon: Icons.mark_email_read_rounded,
                        title: '暂时没有新通知',
                        message: '有新公告或收藏更新时会显示在这里。',
                        action: FilledButton(
                          onPressed: _refresh,
                          child: const Text('刷新'),
                        ),
                      )
                    : JmRefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView.separated(
                          controller: _scroll,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                          itemCount: _items.length + (_loadingMore ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            if (index >= _items.length) {
                              return const Padding(
                                padding: EdgeInsets.all(18),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            return _NotificationCard(item: _items[index]);
                          },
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

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item});

  final JmNotificationItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final text = item.plainContent;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: item.read
            ? Border.all(color: theme.colorScheme.outlineVariant)
            : Border.all(color: JmColors.accent.withValues(alpha: 0.36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!item.read)
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(right: 7),
                  decoration: const BoxDecoration(
                    color: JmColors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              Expanded(
                child: Text(
                  item.title,
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                ),
              ),
              if (item.date.isNotEmpty)
                Text(item.date, style: TextStyle(color: muted, fontSize: 10)),
            ],
          ),
          if (text.isNotEmpty) ...[
            const SizedBox(height: 9),
            _NotificationBody(
              key: ValueKey((item.id, text)),
              text: text,
              color: muted,
            ),
          ],
        ],
      ),
    );
  }
}

class _NotificationBody extends StatefulWidget {
  const _NotificationBody({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  State<_NotificationBody> createState() => _NotificationBodyState();
}

class _NotificationBodyState extends State<_NotificationBody> {
  static const _previewLines = 6;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    var style = DefaultTextStyle.of(
      context,
    ).style.merge(TextStyle(color: widget.color, fontSize: 12, height: 1.55));
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
          maxLines: _previewLines,
        )..layout(maxWidth: constraints.maxWidth);
        final exceedsPreview = painter.didExceedMaxLines;
        painter.dispose();
        final expanded = exceedsPreview && _expanded;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.text,
              maxLines: expanded ? null : _previewLines,
              overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
              style: style,
            ),
            if (exceedsPreview)
              Semantics(
                expanded: expanded,
                child: TextButton(
                  onPressed: () => setState(() => _expanded = !expanded),
                  child: Text(expanded ? '收起全文' : '展开全文'),
                ),
              ),
          ],
        );
      },
    );
  }
}
