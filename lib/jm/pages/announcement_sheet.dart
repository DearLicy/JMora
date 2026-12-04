import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/jm_announcement.dart';
import '../theme/jm_theme.dart';

enum JmAnnouncementDecision { today, acknowledge }

Future<JmAnnouncementDecision?> showJmAnnouncementSheet(
  BuildContext context,
  JmAnnouncement announcement, {
  bool handled = false,
}) {
  return showModalBottomSheet<JmAnnouncementDecision>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        _JmAnnouncementSheet(announcement: announcement, handled: handled),
  );
}

class _JmAnnouncementSheet extends StatefulWidget {
  const _JmAnnouncementSheet({
    required this.announcement,
    required this.handled,
  });

  final JmAnnouncement announcement;
  final bool handled;

  @override
  State<_JmAnnouncementSheet> createState() => _JmAnnouncementSheetState();
}

class _JmAnnouncementSheetState extends State<_JmAnnouncementSheet> {
  bool _opening = false;

  Future<void> _openAction() async {
    final action = widget.announcement.action;
    if (action == null || _opening) return;
    setState(() => _opening = true);
    try {
      await launchUrl(
        Uri.parse(action.url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('暂时无法打开公告链接')));
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.announcement;
    final accent = _accent(item.type);
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(_icon(item.type), color: accent, size: 23),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'JMora 公告',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (item.isImportant) ...[
                              const SizedBox(width: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.13),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  '重要',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _typeLabel(item.type),
                          style: const TextStyle(
                            color: JmColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                item.title,
                style: const TextStyle(
                  fontSize: 23,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item.body,
                style: const TextStyle(
                  color: JmColors.muted,
                  fontSize: 13,
                  height: 1.72,
                ),
              ),
              if (item.action != null) ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _opening ? null : _openAction,
                  icon: _opening
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.open_in_new_rounded, size: 17),
                  label: Text(item.action!.label),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.pop(context, JmAnnouncementDecision.today),
                      child: const Text('今天不再提醒'),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(
                        context,
                        JmAnnouncementDecision.acknowledge,
                      ),
                      child: Text(widget.handled ? '关闭' : '我知道了'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '你也可以在“我的 > 公告中心”查看全部公告。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.38),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _accent(JmAnnouncementType type) => switch (type) {
  JmAnnouncementType.notice => JmColors.accent,
  JmAnnouncementType.activity => JmColors.gold,
  JmAnnouncementType.project => JmColors.mint,
  JmAnnouncementType.maintenance => JmColors.accentSoft,
};

IconData _icon(JmAnnouncementType type) => switch (type) {
  JmAnnouncementType.notice => Icons.campaign_rounded,
  JmAnnouncementType.activity => Icons.celebration_rounded,
  JmAnnouncementType.project => Icons.rocket_launch_rounded,
  JmAnnouncementType.maintenance => Icons.build_rounded,
};

String _typeLabel(JmAnnouncementType type) => switch (type) {
  JmAnnouncementType.notice => '系统公告',
  JmAnnouncementType.activity => '活动通知',
  JmAnnouncementType.project => '新项目',
  JmAnnouncementType.maintenance => '维护通知',
};
