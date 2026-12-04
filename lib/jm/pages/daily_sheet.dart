import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../models/jm_models.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';
import 'login_sheet.dart';

Future<void> showJmDailySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const JmDailySheet(),
  );
}

class JmDailySheet extends StatefulWidget {
  const JmDailySheet({super.key});

  @override
  State<JmDailySheet> createState() => _JmDailySheetState();
}

class _JmDailySheetState extends State<JmDailySheet> {
  JmDailyData? _daily;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final controller = context.read<JmAppController>();
    final user = controller.user;
    if (user == null || !user.isLoggedIn) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final daily = await controller.api.getDaily(user.uid);
      if (!mounted) return;
      setState(() {
        _daily = daily;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _checkIn() async {
    final daily = _daily;
    if (daily == null || _busy) return;
    setState(() => _busy = true);
    try {
      final message = await context.read<JmAppController>().api.checkIn(daily);
      if (!mounted) return;
      showJmMessage(context, message);
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showJmMessage(context, error.toString(), error: true);
    }
  }

  Future<void> _makeup(JmDailyCell cell) async {
    final daily = _daily;
    if (daily == null || _busy) return;
    final now = DateTime.now();
    if (cell.day >= now.day || cell.signed) return;
    final date = DateTime(now.year, now.month, cell.day);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('补签'),
        content: Text('使用一次补签机会，补签 ${now.month} 月 ${cell.day} 日？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('补签'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final message = await context.read<JmAppController>().api.makeup(
        daily,
        date,
      );
      if (!mounted) return;
      showJmMessage(context, message);
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showJmMessage(context, error.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAppController>();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.5);
    final user = controller.user;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
        child: SingleChildScrollView(
          child: user == null || !user.isLoggedIn
              ? JmEmptyState(
                  icon: Icons.calendar_month_rounded,
                  title: '登录后查看签到',
                  message: '签到、补签和 JCoin 记录会同步到你的账号。',
                  action: FilledButton(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await showJmLoginSheet(context);
                    },
                    child: const Text('去登录'),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_rounded,
                          color: JmColors.accent,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            '每日签到',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: JmColors.accentSoft,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (_busy && _daily == null)
                      const SizedBox(
                        height: 240,
                        child: JmLoading(label: '正在读取签到记录'),
                      ),
                    if (_daily != null) ...[
                      const SizedBox(height: 12),
                      _DailyHeader(daily: _daily!),
                      const SizedBox(height: 18),
                      _DailyCalendar(
                        cells: _daily!.record,
                        makeupAvailable: _daily!.makeupAvailable,
                        busy: _busy,
                        onCellTap: _makeup,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: _busy ? null : _checkIn,
                              child: Text(_busy ? '处理中' : '今日签到'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _busy || !_daily!.makeupAvailable
                                  ? null
                                  : () => _showMakeupHint(context),
                              child: Text(
                                '补签 ${_daily!.makeupUsed}/${_daily!.makeupLimit}',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '补签次数以服务端为准；点击本月中未签到的日期即可补签。',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  void _showMakeupHint(BuildContext context) {
    showJmMessage(context, '点击日历中本月已过去且未签到的日期进行补签');
  }
}

class _DailyHeader extends StatelessWidget {
  const _DailyHeader({required this.daily});

  final JmDailyData daily;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3C2326), Color(0xFF231B26)],
        ),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: JmColors.accent.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: JmColors.accentSoft,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  daily.eventName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '连续签到奖励 +${daily.threeDaysExp} EXP · ${daily.sevenDaysCoin} JCoin',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            daily.progress.isEmpty ? '每日' : daily.progress,
            style: const TextStyle(
              color: JmColors.gold,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyCalendar extends StatelessWidget {
  const _DailyCalendar({
    required this.cells,
    required this.makeupAvailable,
    required this.busy,
    required this.onCellTap,
  });

  final List<JmDailyCell> cells;
  final bool makeupAvailable;
  final bool busy;
  final ValueChanged<JmDailyCell> onCellTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateTime.now().day;
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.28);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cells.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 7,
        crossAxisSpacing: 7,
        childAspectRatio: 0.92,
      ),
      itemBuilder: (context, index) {
        final cell = cells[index];
        final isToday = cell.day == today;
        final canMakeup =
            makeupAvailable && !cell.signed && cell.day < today && !busy;
        Color background;
        Color foreground;
        if (cell.signed) {
          background = JmColors.accent;
          foreground = Colors.white;
        } else if (cell.bonus) {
          background = JmColors.gold.withValues(alpha: 0.18);
          foreground = JmColors.gold;
        } else if (isToday) {
          background = JmColors.accent.withValues(alpha: 0.16);
          foreground = JmColors.accentSoft;
        } else if (cell.day < today && canMakeup) {
          background = JmColors.surfaceHigh;
          foreground = theme.colorScheme.onSurface.withValues(alpha: 0.7);
        } else {
          background = theme.colorScheme.surfaceContainerLow;
          foreground = muted;
        }
        return JmPressable(
          borderRadius: BorderRadius.circular(13),
          onTap: canMakeup ? () => onCellTap(cell) : null,
          semanticLabel: '${cell.day} 日${cell.signed ? '已签到' : '补签'}',
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: isToday
                    ? JmColors.accent.withValues(alpha: 0.65)
                    : Colors.transparent,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  cell.day.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: foreground,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Icon(
                  cell.signed
                      ? Icons.check_rounded
                      : cell.bonus
                      ? Icons.auto_awesome_rounded
                      : canMakeup
                      ? Icons.touch_app_rounded
                      : Icons.circle_outlined,
                  size: 12,
                  color: foreground.withValues(alpha: cell.signed ? 1 : 0.7),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
