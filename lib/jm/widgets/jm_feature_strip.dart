import 'package:flutter/material.dart';

import '../pages/blog_pages.dart';
import '../pages/bonus_page.dart';
import '../pages/community_pages.dart';
import '../pages/games_page.dart';
import '../pages/novel_pages.dart';
import '../pages/tasks_page.dart';
import '../pages/weekly_page.dart';
import '../theme/jm_theme.dart';
import 'jm_pressable.dart';

class JmFeatureStrip extends StatelessWidget {
  const JmFeatureStrip({super.key, this.desktop = false});

  final bool desktop;

  static const _features = <_Feature>[
    _Feature(
      icon: Icons.leaderboard_rounded,
      title: '周榜',
      subtitle: '每期排行',
      color: Color(0xFFFFB347),
      page: JmWeeklyPage(),
    ),
    _Feature(
      icon: Icons.menu_book_rounded,
      title: '专栏',
      subtitle: '公告与杂谈',
      color: Color(0xFF7ED6C2),
      page: JmBlogsPage(),
    ),
    _Feature(
      icon: Icons.forum_rounded,
      title: '讨论',
      subtitle: '作品话题',
      color: Color(0xFF9EB7FF),
      page: JmForumPage(),
    ),
    _Feature(
      icon: Icons.sports_esports_rounded,
      title: '游戏',
      subtitle: '官方游戏库',
      color: Color(0xFFFF8E8E),
      page: JmGamesPage(),
    ),
    _Feature(
      icon: Icons.auto_stories_rounded,
      title: '小说',
      subtitle: '文字阅读',
      color: Color(0xFFD6A8FF),
      page: JmNovelsPage(),
    ),
    _Feature(
      icon: Icons.card_giftcard_rounded,
      title: '番赏',
      subtitle: '活动与福利',
      color: Color(0xFFF5D36B),
      page: JmBonusPage(),
    ),
    _Feature(
      icon: Icons.workspace_premium_rounded,
      title: '任务',
      subtitle: 'JCoin 与 EXP',
      color: Color(0xFF78D6A6),
      page: JmTasksPage(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    if (desktop) {
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: _features
            .map(
              (feature) => SizedBox(
                width: 132,
                child: _FeatureTile(feature: feature, compact: true),
              ),
            )
            .toList(growable: false),
      );
    }
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _features.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) => SizedBox(
          width: 112,
          child: _FeatureTile(feature: _features[index]),
        ),
      ),
    );
  }
}

/// 首页只展示三个核心入口，保持 Dramora 的低信息密度首页节奏。
class JmPrimaryShortcutStrip extends StatelessWidget {
  const JmPrimaryShortcutStrip({super.key, this.horizontalPadding = 16});

  final double horizontalPadding;

  static const _shortcuts = <_Shortcut>[
    _Shortcut(
      keyName: 'weekly',
      icon: Icons.leaderboard_rounded,
      title: '周榜',
      subtitle: '追本周热门',
      page: JmWeeklyPage(),
    ),
    _Shortcut(
      keyName: 'community',
      icon: Icons.forum_rounded,
      title: '讨论',
      subtitle: '聊作品话题',
      page: JmForumPage(),
    ),
    _Shortcut(
      keyName: 'tasks',
      icon: Icons.workspace_premium_rounded,
      title: '任务',
      subtitle: '领 JCoin 与 EXP',
      page: JmTasksPage(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 18, horizontalPadding, 2),
      child: SizedBox(
        height: 100,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < _shortcuts.length; index++) ...[
              if (index > 0) const SizedBox(width: 10),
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
    final theme = Theme.of(context);
    return Material(
      key: ValueKey('jm-home-shortcut-${shortcut.keyName}'),
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: JmPressable(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => shortcut.page)),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(shortcut.icon, color: JmColors.accent, size: 22),
              const SizedBox(height: 10),
              Text(
                shortcut.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                shortcut.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.42),
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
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

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.feature, this.compact = false});

  final _Feature feature;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: JmPressable(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => feature.page)),
        borderRadius: BorderRadius.circular(16),
        semanticLabel: feature.title,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            compact ? 10 : 11,
            12,
            compact ? 10 : 11,
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 30 : 32,
                height: compact ? 30 : 32,
                decoration: BoxDecoration(
                  color: feature.color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(feature.icon, color: feature.color, size: 18),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feature.title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      feature.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.45,
                        ),
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Feature {
  const _Feature({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.page,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Widget page;
}
