import 'package:flutter/material.dart';

import '../services/jm_video_history_store.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import 'jm_pressable.dart';
import 'jm_widgets.dart';

class JmVideoHistoryCard extends StatelessWidget {
  const JmVideoHistoryCard({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onRemove,
    this.width = 228,
  });

  final JmVideoHistoryEntry entry;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final double width;

  @override
  Widget build(BuildContext context) {
    final remaining = entry.duration - entry.position;
    final percent = (entry.progress * 100).round();
    return SizedBox(
      width: width,
      child: Stack(
        children: [
          Positioned.fill(
            child: JmPressable(
              key: ValueKey('jm-movie-history-${entry.contentId}'),
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              semanticLabel: '继续观看 ${entry.title}，已看 $percent%',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          JmCoverImage(
                            url: entry.poster,
                            title: entry.title,
                            radius: 0,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0xA6000000)],
                                stops: [0.45, 1],
                              ),
                            ),
                          ),
                          const Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Color(0x99000000),
                                shape: BoxShape.circle,
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 9,
                            right: 9,
                            bottom: 9,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                minHeight: 3,
                                value: entry.progress,
                                color: JmColors.accent,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.28,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '已看 $percent% · 剩余 ${jmDurationLabel(remaining.inSeconds)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: JmColors.muted,
                      fontSize: 9.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: Material(
              color: Colors.black.withValues(alpha: 0.54),
              shape: const CircleBorder(),
              child: IconButton(
                key: ValueKey('jm-movie-history-remove-${entry.contentId}'),
                onPressed: onRemove,
                tooltip: '移除观看记录',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
