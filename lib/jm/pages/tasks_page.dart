import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../models/jm_models.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_refresh_indicator.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';
import 'login_sheet.dart';

class JmTasksPage extends StatefulWidget {
  const JmTasksPage({super.key});

  @override
  State<JmTasksPage> createState() => _JmTasksPageState();
}

class _JmTasksPageState extends State<JmTasksPage> {
  static const _types = <JmSegment<String>>[
    JmSegment(value: 'title', label: '称号', icon: Icons.badge_outlined),
    JmSegment(value: 'badge', label: '徽章', icon: Icons.military_tech_outlined),
    JmSegment(value: 'coin', label: 'JCoin', icon: Icons.toll_outlined),
    JmSegment(value: 'exp', label: 'EXP', icon: Icons.trending_up_rounded),
  ];

  final Map<String, JmTaskPage> _cache = {};
  List<JmTaskItem> _items = const [];
  String _type = 'title';
  String _filter = 'my';
  String _message = '';
  String? _error;
  String? _busyId;
  bool _loading = true;
  int _requestSerial = 0;

  String get _cacheKey => _keyFor(_type, _filter);

  static String _keyFor(String type, String filter) =>
      '$type:${filter.isEmpty ? 'default' : filter}';

  bool get _supportsFilter => _type == 'title' || _type == 'badge';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool force = false}) async {
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _items = const [];
        _message = '';
        _error = null;
      });
      return;
    }
    final key = _cacheKey;
    final cached = _cache[key];
    if (!force && cached != null) {
      if (!mounted) return;
      setState(() {
        _items = cached.items;
        _message = cached.message;
        _loading = false;
        _error = null;
      });
      return;
    }

    final serial = ++_requestSerial;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await controller.api.getTasks(type: _type, filter: _filter);
      if (!mounted || serial != _requestSerial || key != _cacheKey) return;
      _cache[key] = page;
      setState(() {
        _items = page.items;
        _message = page.message;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || serial != _requestSerial || key != _cacheKey) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _login() async {
    await showJmLoginSheet(context);
    if (!mounted) return;
    _cache.clear();
    await _load(force: true);
  }

  void _selectType(String type) {
    if (type == _type) return;
    final filter = (type == 'title' || type == 'badge') ? 'my' : '';
    final cached = _cache[_keyFor(type, filter)];
    setState(() {
      _type = type;
      _filter = filter;
      _items = cached?.items ?? const [];
      _message = cached?.message ?? '';
      _loading = cached == null;
      _error = null;
      _busyId = null;
    });
    unawaited(_load());
  }

  void _selectFilter(String filter) {
    if (filter == _filter) return;
    final cached = _cache[_keyFor(_type, filter)];
    setState(() {
      _filter = filter;
      _items = cached?.items ?? const [];
      _message = cached?.message ?? '';
      _loading = cached == null;
      _error = null;
      _busyId = null;
    });
    unawaited(_load());
  }

  String? _currentTitle() => context.read<JmAppController>().user?.levelName;

  Future<void> _selectTitle(JmTaskItem task) async {
    final controller = context.read<JmAppController>();
    final user = controller.user;
    if (_busyId != null || !task.canSelect || user == null) return;
    if (task.content.isNotEmpty && task.content == user.levelName) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('切换当前称号？'),
        content: Text(
          '将把「${task.content.isEmpty ? task.name : task.content}」显示在你的个人资料和互动信息中。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const ValueKey('jm-task-title-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('确认切换'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busyId = task.id);
    try {
      final result = await controller.api.changeTaskSelection(
        type: task.type,
        taskId: task.id,
      );
      if (!mounted || controller.user == null) return;
      if (!result.success) {
        showJmMessage(context, result.message, error: true);
        return;
      }
      await controller.replaceUser(
        controller.user!.copyWith(levelName: task.content),
      );
      if (!mounted) return;
      _cache.removeWhere((key, _) => key.startsWith('title:'));
      showJmMessage(
        context,
        result.message.isEmpty ? '当前称号已切换' : result.message,
      );
      await _load(force: true);
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _buyBadge(JmTaskItem task) async {
    final controller = context.read<JmAppController>();
    final user = controller.user;
    if (_busyId != null || !task.isBadge || task.done || task.coin <= 0) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('购买徽章？'),
        content: Text('将花费 ${task.coin} JCoin 购买「${task.name}」。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const ValueKey('jm-task-badge-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('确认购买'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busyId = task.id);
    try {
      final result = await controller.api.purchaseTaskItem(taskId: task.id);
      if (!mounted) return;
      if (!result.success) {
        showJmMessage(context, result.message, error: true);
        return;
      }
      final refreshed = controller.user ?? user;
      if (refreshed != null) {
        final badges = [...refreshed.badges];
        if (task.content.isNotEmpty && !badges.contains(task.content)) {
          badges.add(task.content);
        }
        await controller.replaceUser(
          refreshed.copyWith(
            coin: (refreshed.coin - task.coin).clamp(0, 1 << 31).toInt(),
            badges: badges,
          ),
        );
      }
      if (!mounted) return;
      _cache.removeWhere((key, _) => key.startsWith('badge:'));
      showJmMessage(
        context,
        result.message.isEmpty ? '徽章购买成功' : result.message,
      );
      if (mounted) {
        setState(() => _filter = 'my');
        await _load(force: true);
      }
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAppController>();
    final user = controller.user;
    return Scaffold(
      appBar: AppBar(title: const Text('任务与奖励')),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1180,
          child: !controller.isLoggedIn
              ? JmEmptyState(
                  icon: Icons.workspace_premium_rounded,
                  title: '登录后查看任务与奖励',
                  message: '称号、徽章、JCoin 和 EXP 进度由官方账号同步。',
                  action: FilledButton(
                    onPressed: _login,
                    child: const Text('登录'),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                      child: _TaskOverview(user: user),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: JmSegmentedControl<String>(
                        segments: _types,
                        selected: _type,
                        onChanged: _selectType,
                        compact: true,
                      ),
                    ),
                    if (_supportsFilter) ...[
                      const SizedBox(height: 9),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: JmSegmentedControl<String>(
                          segments: const [
                            JmSegment(value: 'my', label: '我的'),
                            JmSegment(value: 'all', label: '全部'),
                          ],
                          selected: _filter,
                          onChanged: _selectFilter,
                          compact: true,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Expanded(child: _buildBody(controller)),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildBody(JmAppController controller) {
    if (_loading && _items.isEmpty) {
      return const JmLoading(label: '正在读取任务与奖励');
    }
    if (_error != null && _items.isEmpty) {
      return JmErrorState(message: _error!, onRetry: () => _load(force: true));
    }
    if (_items.isEmpty) {
      return JmRefreshIndicator(
        onRefresh: () => _load(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 40),
          children: [
            JmEmptyState(
              icon: _type == 'badge'
                  ? Icons.military_tech_outlined
                  : Icons.auto_awesome_outlined,
              title: _emptyTitle,
              message: _message.isEmpty ? '稍后再来看看，或下拉刷新。' : _message,
            ),
          ],
        ),
      );
    }
    final currentTitle = _currentTitle() ?? '';
    if (_type == 'badge') {
      return JmRefreshIndicator(
        onRefresh: () => _load(force: true),
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          physics: const AlwaysScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 188,
            crossAxisSpacing: 10,
            mainAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemCount: _items.length,
          itemBuilder: (context, index) {
            final task = _items[index];
            return _BadgeTaskCard(
              key: ValueKey('jm-task-card-${task.id}'),
              task: task,
              imageUrl: controller.api.assetUrl(task.content),
              busy: _busyId == task.id,
              onBuy: () => unawaited(_buyBadge(task)),
            );
          },
        ),
      );
    }
    return JmRefreshIndicator(
      onRefresh: () => _load(force: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final task = _items[index];
          if (task.isTitle) {
            return _TitleTaskCard(
              key: ValueKey('jm-task-card-${task.id}'),
              task: task,
              current: task.content.isNotEmpty && task.content == currentTitle,
              busy: _busyId == task.id,
              onSelect: () => unawaited(_selectTitle(task)),
            );
          }
          return _ProgressTaskCard(
            key: ValueKey('jm-task-card-${task.id}'),
            task: task,
          );
        },
      ),
    );
  }

  String get _emptyTitle => switch (_type) {
    'badge' => '没有可显示的徽章',
    'coin' => '暂无 JCoin 任务',
    'exp' => '暂无 EXP 任务',
    _ => '没有可显示的称号',
  };
}

class _TaskOverview extends StatelessWidget {
  const _TaskOverview({required this.user});

  final JmUser? user;

  @override
  Widget build(BuildContext context) {
    final current = user?.levelName.trim() ?? '';
    return JmPanel(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: JmColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.workspace_premium_rounded, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '称号、徽章与每日进度',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  current.isEmpty ? '还没有设置当前称号' : '当前称号：$current',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.jmMuted, fontSize: 10.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${jmCount(user?.coin ?? 0)}\nJCoin',
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: JmColors.gold,
              fontSize: 10,
              height: 1.25,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleTaskCard extends StatelessWidget {
  const _TitleTaskCard({
    super.key,
    required this.task,
    required this.current,
    required this.busy,
    required this.onSelect,
  });

  final JmTaskItem task;
  final bool current;
  final bool busy;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: current
            ? Border.all(color: JmColors.accent.withValues(alpha: 0.46))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: JmColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.badge_outlined, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.content.isEmpty ? task.name : task.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      task.name.isEmpty ? '称号' : task.name,
                      style: TextStyle(color: muted, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              if (current)
                const _TaskPill(label: '当前称号', accent: true)
              else if (!task.done)
                _TaskPill(label: '未解锁'),
            ],
          ),
          if (!task.done) ...[
            const SizedBox(height: 10),
            Text('完成对应条件后解锁', style: TextStyle(color: muted, fontSize: 10)),
          ] else if (!current) ...[
            const SizedBox(height: 11),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: ValueKey('jm-task-title-select-${task.id}'),
                onPressed: busy ? null : onSelect,
                icon: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 17),
                label: const Text('设为当前称号'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressTaskCard extends StatelessWidget {
  const _ProgressTaskCard({super.key, required this.task});

  final JmTaskItem task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final isCoin = task.type == 'coin';
    final progress = task.progress.clamp(0.0, 1.0).toDouble();
    return Container(
      key: ValueKey('jm-task-progress-${task.id}'),
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (isCoin ? JmColors.gold : JmColors.mint).withValues(
                    alpha: 0.12,
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isCoin ? Icons.toll_outlined : Icons.trending_up_rounded,
                  color: isCoin ? JmColors.gold : JmColors.mint,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  task.name.isEmpty ? '每日任务' : task.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _TaskPill(label: task.rewardLabel, accent: true),
            ],
          ),
          if (task.target > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: theme.colorScheme.surfaceContainerHigh,
                color: task.completed ? JmColors.mint : JmColors.accent,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  '${task.current} / ${task.target}',
                  style: TextStyle(color: muted, fontSize: 9.5),
                ),
                const Spacer(),
                Text(
                  task.completed ? '已完成' : '进行中',
                  style: TextStyle(
                    color: task.completed ? JmColors.mint : muted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 9),
            Text('进度由官方账号同步', style: TextStyle(color: muted, fontSize: 10)),
          ],
        ],
      ),
    );
  }
}

class _BadgeTaskCard extends StatelessWidget {
  const _BadgeTaskCard({
    super.key,
    required this.task,
    required this.imageUrl,
    required this.busy,
    required this.onBuy,
  });

  final JmTaskItem task;
  final String imageUrl;
  final bool busy;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final owned = task.done;
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        Icons.military_tech_outlined,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
        size: 30,
      ),
    );
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: imageUrl.trim().isEmpty
                ? placeholder
                : JmBrowserImage(
                    url: imageUrl,
                    fit: BoxFit.contain,
                    borderRadius: BorderRadius.circular(13),
                    placeholder: placeholder,
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            task.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (owned)
            const _TaskPill(label: '已拥有', accent: true)
          else
            FilledButton(
              key: ValueKey('jm-task-badge-buy-${task.id}'),
              onPressed: busy ? null : onBuy,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: const TextStyle(fontSize: 10.5),
              ),
              child: busy
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text('${task.coin} JCoin'),
            ),
        ],
      ),
    );
  }
}

class _TaskPill extends StatelessWidget {
  const _TaskPill({required this.label, this.accent = false});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ? JmColors.accent : context.jmMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
