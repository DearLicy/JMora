import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';
import 'reader_page.dart';

class JmRecentReadingPage extends StatelessWidget {
  const JmRecentReadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAppController>();
    final items = controller.readingHistory;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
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
                  message: '打开任意章节后，会在这里保留最近阅读进度。',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 42),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Material(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(18),
                      child: JmPressable(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => JmReaderPage(
                              readId: item.readId,
                              albumId: item.albumId,
                              title: item.chapterTitle.isEmpty
                                  ? item.albumTitle
                                  : item.chapterTitle,
                              albumTitle: item.albumTitle,
                              coverUrl: item.coverUrl,
                              initialPage: item.page,
                            ),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(18),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 64,
                                height: 86,
                                child: JmCoverImage(
                                  url: item.coverUrl,
                                  title: item.albumTitle,
                                  radius: 12,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.albumTitle.isEmpty
                                          ? 'JM${item.albumId}'
                                          : item.albumTitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      item.chapterTitle.isEmpty
                                          ? '上次读到第 ${item.page} 页'
                                          : '${item.chapterTitle} · 第 ${item.page} 页',
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      _relativeTime(item.updatedAt),
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 9.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => controller
                                    .removeReadingHistory(item.albumId),
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: muted,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
        content: const Text('只会清除本机的阅读进度，不影响账号收藏和追漫。'),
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

  String _relativeTime(int timestamp) {
    if (timestamp <= 0) return '';
    final at = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final diff = DateTime.now().difference(at);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays < 30) return '${diff.inDays} 天前';
    return '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}';
  }
}
