import 'package:flutter/material.dart';

import '../pages/community_pages.dart';
import '../pages/tasks_page.dart';
import '../pages/weekly_page.dart';
import '../theme/jm_theme.dart';
import 'jm_pressable.dart';
import 'jm_ui.dart';

/// 首页三个高频入口，使用一个组合面板而不是一组独立卡片。
class JmPrimaryShortcutStrip extends StatelessWidget {
  const JmPrimaryShortcutStrip({super.key, this.horizontalPadding = 16});

  final double horizontalPadding;

  static const _shortcuts = <_Shortcut>[
    _Shortcut(
      keyName: 'weekly',
      icon: Icons.leaderboard_rounded,
      title: '周榜',
      subtitle: '本周热门',
      page: JmWeeklyPage(),
    ),
    _Shortcut(
      keyName: 'community',
      icon: Icons.forum_rounded,
      title: '讨论',
      subtitle: '作品话题',
      page: JmForumPage(),
    ),
    _Shortcut(
      keyName: 'tasks',
      icon: Icons.workspace_premium_rounded,
      title: '任务',
      subtitle: 'JCoin 与 EXP',
      page: JmTasksPage(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 18, horizontalPadding, 2),
      child: JmPanel(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            for (var index = 0; index < _shortcuts.length; index++) ...[
              if (index > 0)
                SizedBox(
                  height: 42,
                  child: VerticalDivider(color: context.jmLine),
                ),
              Expanded(child: _ShortcutCard(shortcut: _shortcuts[index])),
            ],
          ],
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({required this.shortcut});

  final _Shortcut shortcut;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      key: ValueKey('jm-home-shortcut-${shortcut.keyName}'),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => shortcut.page)),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: context.jmSurfaceMuted,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(shortcut.icon, color: context.jmOnSurface, size: 20),
            ),
            const SizedBox(height: 7),
            Text(
              shortcut.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              shortcut.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.jmMuted, fontSize: 8.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shortcut {
  const _Shortcut({
    required this.keyName,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.page,
  });

  final String keyName;
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget page;
}
