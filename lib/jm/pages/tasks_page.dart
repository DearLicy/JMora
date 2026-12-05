import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_widgets.dart';
import 'login_sheet.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmTasksPage extends StatefulWidget {
  const JmTasksPage({super.key});

  @override
  State<JmTasksPage> createState() => _JmTasksPageState();
}

class _JmTasksPageState extends State<JmTasksPage> {
  List<JmTaskItem> _items = const [];
  String _message = '';
  bool _loading = true;
  String? _claimingId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      setState(() {
        _loading = false;
        _items = const [];
        _message = '';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await controller.api.getTasks();
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _message = page.message;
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

  Future<void> _login() async {
    await showJmLoginSheet(context);
    if (mounted) await _load();
  }

  Future<void> _claimTask(JmTaskItem task) async {
    if (_claimingId != null || !task.canClaim) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('领取任务奖励？'),
        content: Text(
          task.reward.isEmpty ? '奖励内容以官方服务器处理结果为准。' : '将领取：${task.reward}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const ValueKey('jm-task-claim-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('领取'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _claimingId = task.id);
    try {
      final result = await context.read<JmAppController>().api.claimTaskReward(
        taskId: task.id,
      );
      if (!mounted) return;
      if (!result.success) {
        showJmMessage(context, result.message, error: true);
        return;
      }
      showJmMessage(context, result.message.isEmpty ? '奖励已领取' : result.message);
      await _load();
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _claimingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAppController>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Scaffold(
      appBar: AppBar(title: const Text('任务与奖励')),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 940,
          child: !controller.isLoggedIn
              ? JmEmptyState(
                  icon: Icons.workspace_premium_rounded,
                  title: '登录后查看任务',
                  message: 'JCoin、EXP 与徽章任务由官方账号同步。',
                  action: FilledButton(
                    onPressed: _login,
                    child: const Text('登录'),
                  ),
                )
              : _loading
              ? const JmLoading(label: '正在读取任务')
              : _error != null
              ? JmErrorState(message: _error!, onRetry: _load)
              : _items.isEmpty
              ? JmEmptyState(
                  icon: Icons.task_alt_rounded,
                  title: '暂时没有可领取任务',
                  message: _message.isEmpty ? '稍后再来看看，或下拉刷新。' : _message,
                  action: FilledButton(
                    onPressed: _load,
                    child: const Text('刷新'),
                  ),
                )
              : JmRefreshIndicator(
                  color: JmColors.accent,
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _items.length + (_message.isEmpty ? 0 : 1),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == _items.length) {
                        return Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            _message,
                            style: TextStyle(color: muted, fontSize: 11.5),
                          ),
                        );
                      }
                      final task = _items[index];
                      return _TaskCard(
                        key: ValueKey('jm-task-card-${task.id}'),
                        task: task,
                        claiming: _claimingId == task.id,
                        onClaim: () => unawaited(_claimTask(task)),
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    super.key,
    required this.task,
    required this.claiming,
    required this.onClaim,
  });

  final JmTaskItem task;
  final bool claiming;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Container(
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
                  color: JmColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: JmColors.accent,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (task.description.isNotEmpty)
                      Text(
                        task.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: muted,
                          fontSize: 10.5,
                          height: 1.4,
                        ),
                      ),
                  ],
                ),
              ),
              if (task.reward.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: JmColors.gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    task.reward,
                    style: const TextStyle(
                      color: JmColors.gold,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (task.target > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: task.progress,
                minHeight: 5,
                backgroundColor: theme.colorScheme.surfaceContainerHigh,
                color: task.canClaim ? JmColors.mint : JmColors.accent,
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
                  task.claimed
                      ? '已完成'
                      : task.canClaim
                      ? '可领取'
                      : '进行中',
                  style: TextStyle(
                    color: task.claimed
                        ? muted
                        : task.canClaim
                        ? JmColors.mint
                        : JmColors.accent,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
          if (task.canClaim) ...[
            const SizedBox(height: 11),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: ValueKey('jm-task-claim-${task.id}'),
                onPressed: claiming ? null : onClaim,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: claiming
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('领取奖励'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
