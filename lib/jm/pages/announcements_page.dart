import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/jm_announcement.dart';
import '../services/jm_announcement_service.dart';
import '../theme/jm_theme.dart';
import 'announcement_sheet.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmAnnouncementsPage extends StatefulWidget {
  const JmAnnouncementsPage({super.key});

  @override
  State<JmAnnouncementsPage> createState() => _JmAnnouncementsPageState();
}

class _JmAnnouncementsPageState extends State<JmAnnouncementsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<JmAnnouncementController>().refresh(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAnnouncementController>();
    final items = controller.activeAnnouncements;
    return Scaffold(
      appBar: AppBar(
        title: const Text('公告中心'),
        actions: [
          IconButton(
            onPressed: controller.isRefreshing
                ? null
                : () => controller.refresh(force: true),
            icon: controller.isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: JmRefreshIndicator(
        color: JmColors.accent,
        onRefresh: () => controller.refresh(force: true),
        child: items.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(
                    height: 420,
                    child: Center(
                      child: Text(
                        '暂时没有公告',
                        style: TextStyle(color: JmColors.muted),
                      ),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
                itemCount: items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index == 0) return _StatusLine(controller: controller);
                  final item = items[index - 1];
                  return _AnnouncementCard(
                    item: item,
                    unread: !controller.isAcknowledged(item.id),
                    onTap: () async {
                      final decision = await showJmAnnouncementSheet(
                        context,
                        item,
                        handled: controller.isAcknowledged(item.id),
                      );
                      if (decision == JmAnnouncementDecision.today) {
                        await controller.snoozeToday(item.id);
                      } else if (decision ==
                          JmAnnouncementDecision.acknowledge) {
                        await controller.acknowledge(item.id);
                      }
                    },
                  );
                },
              ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.controller});

  final JmAnnouncementController controller;

  @override
  Widget build(BuildContext context) {
    final error = controller.lastError;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        error ?? '已同步远程公告 · ${controller.announcements.length} 条记录',
        style: TextStyle(
          color: error == null ? JmColors.muted : JmColors.accentSoft,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.item,
    required this.unread,
    required this.onTap,
  });

  final JmAnnouncement item;
  final bool unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Material(
      color: color.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        semanticLabel: item.title,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(17, 16, 15, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: JmColors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      _typeLabel(item.type),
                      style: const TextStyle(
                        color: JmColors.accent,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (item.isImportant) ...[
                    const SizedBox(width: 7),
                    const Text(
                      '重要',
                      style: TextStyle(
                        color: JmColors.accentSoft,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (unread)
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: JmColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: JmColors.muted,
                  fontSize: 12,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    _date(item.publishedAt.toLocal()),
                    style: const TextStyle(
                      color: JmColors.muted,
                      fontSize: 9.5,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: JmColors.muted,
                    size: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _typeLabel(JmAnnouncementType type) => switch (type) {
  JmAnnouncementType.notice => '系统公告',
  JmAnnouncementType.activity => '活动通知',
  JmAnnouncementType.project => '新项目',
  JmAnnouncementType.maintenance => '维护通知',
};

String _date(DateTime value) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${value.year}.${two(value.month)}.${two(value.day)} '
      '${two(value.hour)}:${two(value.minute)}';
}
