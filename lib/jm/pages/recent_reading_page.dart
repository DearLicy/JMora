import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../widgets/jm_reading_history_tile.dart';
import '../widgets/jm_widgets.dart';
import 'reading_history_resume.dart';

class JmRecentReadingPage extends StatelessWidget {
  const JmRecentReadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAppController>();
    final items = controller.readingHistory;
    return Scaffold(
      appBar: AppBar(
        title: const Text('最近阅读'),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () => _clear(context),
              child: const Text('清空'),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 980,
          child: items.isEmpty
              ? const JmEmptyState(
                  icon: Icons.history_rounded,
                  title: '还没有阅读记录',
                  message: '打开漫画、小说或专栏后，会在这里保留最近阅读位置。',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 42),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return JmReadingHistoryTile(
                      key: ValueKey('jm-reading-history-${item.contentKey}'),
                      item: item,
                      onTap: () => openJmReadingHistoryEntry(context, item),
                      onRemove: () => controller.removeReadingEntry(item),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Future<void> _clear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空最近阅读？'),
        content: const Text('会同时清除本机的漫画、小说和专栏阅读进度，不影响账号收藏和追漫。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('保留'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<JmAppController>().clearReadingHistory();
    }
  }
}
