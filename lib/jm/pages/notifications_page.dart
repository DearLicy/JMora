import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../models/jm_models.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_widgets.dart';
import 'login_sheet.dart';

class JmNotificationsPage extends StatefulWidget {
  const JmNotificationsPage({super.key});

  @override
  State<JmNotificationsPage> createState() => _JmNotificationsPageState();
}

class _JmNotificationsPageState extends State<JmNotificationsPage> {
  List<JmNotificationItem> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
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
      final page = await controller.api.getNotifications();
      if (!mounted) return;
      setState(() {
        _items = page.items;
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

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAppController>();
    if (!controller.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('站内通知')),
        body: JmEmptyState(
          icon: Icons.notifications_none_rounded,
          title: '登录后查看通知',
          message: '收藏更新、系统公告和站内提醒会集中在这里。',
          action: FilledButton(
            onPressed: () async {
              await showJmLoginSheet(context);
              if (mounted) _load();
            },
            child: const Text('登录账号'),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('站内通知'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const JmLoading(label: '正在读取通知')
          : _error != null
          ? JmErrorState(message: _error!, onRetry: _load)
          : _items.isEmpty
          ? JmEmptyState(
              icon: Icons.mark_email_read_rounded,
              title: '暂时没有新通知',
              message: '有新公告或收藏更新时会显示在这里。',
              action: FilledButton(onPressed: _load, child: const Text('刷新')),
            )
          : RefreshIndicator(
              color: JmColors.accent,
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 44),
                itemCount: _items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) =>
                    _NotificationCard(item: _items[index]),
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
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: item.read
            ? null
            : Border.all(color: JmColors.accent.withValues(alpha: 0.35)),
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
            Text(
              text,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: muted, fontSize: 12, height: 1.55),
            ),
          ],
        ],
      ),
    );
  }
}
