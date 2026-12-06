import 'package:flutter/material.dart';

import '../models/jm_models.dart';
import '../theme/jm_theme.dart';
import 'jm_pressable.dart';
import 'jm_widgets.dart';

class JmReadingHistoryTile extends StatelessWidget {
  const JmReadingHistoryTile({
    super.key,
    required this.item,
    required this.onTap,
    this.onRemove,
  });

  final JmReadingPosition item;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    final progress = item.progress.clamp(0, 1).toDouble();
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        semanticLabel: '${item.kindLabel} ${item.displayTitle}',
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 86,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    JmCoverImage(
                      url: item.coverUrl,
                      title: item.displayTitle,
                      radius: 12,
                    ),
                    if (progress > 0)
                      Positioned(
                        left: 7,
                        right: 7,
                        bottom: 7,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 3,
                            backgroundColor: Colors.white24,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: JmColors.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _kindIcon(item.kind),
                                size: 11,
                                color: JmColors.accent,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                item.kindLabel,
                                style: const TextStyle(
                                  color: JmColors.accent,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _relativeTime(item.updatedAt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(color: muted, fontSize: 9.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      item.displayTitle,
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
                      item.progressLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: muted, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  tooltip: '从最近阅读移除',
                  icon: Icon(Icons.close_rounded, color: muted, size: 18),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _kindIcon(JmReadingKind kind) => switch (kind) {
  JmReadingKind.comic => Icons.photo_library_outlined,
  JmReadingKind.novel => Icons.auto_stories_outlined,
  JmReadingKind.article => Icons.article_outlined,
};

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
