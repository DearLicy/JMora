import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_metadata.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../services/jm_announcement_service.dart';
import '../services/jm_update_service.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_pressable.dart';
import 'announcement_sheet.dart';
import 'category_page.dart';
import 'home_page.dart';
import 'movies_page.dart';
import 'profile_page.dart';
import 'update_sheet.dart';

class JmRootShell extends StatefulWidget {
  const JmRootShell({super.key});

  static const navigationItems = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home_rounded, '首页'),
    (Icons.grid_view_outlined, Icons.grid_view_rounded, '分类'),
    (Icons.movie_outlined, Icons.movie_rounded, '影片'),
    (Icons.person_outline_rounded, Icons.person_rounded, '我的'),
  ];

  @override
  State<JmRootShell> createState() => _JmRootShellState();
}

class _JmRootShellState extends State<JmRootShell> with WidgetsBindingObserver {
  static const _updateCheckedKey = 'jmora.update.last_checked.v1';

  int _index = 0;
  final Set<int> _visited = {0};
  bool _startupChecksRunning = false;
  bool _announcementSheetOpen = false;
  String? _pendingAnnouncementId;

  static const _pages = <Widget>[
    JmHomePage(),
    JmCategoryPage(),
    JmMoviesPage(),
    JmProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_runStartupChecks());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_refreshAnnouncementsOnResume());
      unawaited(_maybeCheckUpdate());
    }
  }

  Future<void> _runStartupChecks() async {
    _startupChecksRunning = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;
      final preferences = context.read<JmPreferencesController>();
      await _refreshAnnouncements(force: true);
      if (!mounted) return;
      if (preferences.autoCheckUpdate) await _maybeCheckUpdate();
    } finally {
      _startupChecksRunning = false;
      if (mounted) {
        final pending = _pendingAnnouncementId;
        final preferences = context.read<JmPreferencesController>();
        if (pending != null && preferences.announcementPopup) {
          _pendingAnnouncementId = null;
          unawaited(_maybeShowAnnouncement(requestedId: pending));
        } else if (preferences.announcementPopup) {
          unawaited(_maybeShowAnnouncement());
        }
      }
    }
  }

  Future<void> _refreshAnnouncementsOnResume() async {
    if (!mounted) return;
    if (!context.read<JmPreferencesController>().announcementPopup) return;
    await context.read<JmAnnouncementController>().refreshIfStale();
    if (mounted) await _maybeShowAnnouncement();
  }

  Future<void> _refreshAnnouncements({required bool force}) async {
    if (!mounted) return;
    await context.read<JmAnnouncementController>().refresh(force: force);
  }

  Future<void> _maybeShowAnnouncement({String? requestedId}) async {
    if (!mounted || _announcementSheetOpen) {
      if (requestedId != null) _pendingAnnouncementId = requestedId;
      return;
    }
    if (_startupChecksRunning) {
      if (requestedId != null) _pendingAnnouncementId = requestedId;
      return;
    }
    if (!context.read<JmPreferencesController>().announcementPopup) return;
    final controller = context.read<JmAnnouncementController>();
    await controller.bootstrap();
    final announcement = requestedId == null
        ? controller.nextEligible
        : controller.announcementById(requestedId);
    if (announcement == null || !mounted) return;
    _announcementSheetOpen = true;
    final handled =
        controller.isAcknowledged(announcement.id) ||
        controller.isSnoozed(announcement.id);
    final decision = await showJmAnnouncementSheet(
      context,
      announcement,
      handled: handled,
    );
    if (decision == JmAnnouncementDecision.today) {
      await controller.snoozeToday(announcement.id);
    } else if (decision == JmAnnouncementDecision.acknowledge ||
        (decision == null && !handled)) {
      await controller.acknowledge(announcement.id);
    }
    _announcementSheetOpen = false;
  }

  Future<void> _maybeCheckUpdate() async {
    if (!context.read<JmPreferencesController>().autoCheckUpdate) return;
    final prefs = await SharedPreferences.getInstance();
    final checkedAt = DateTime.tryParse(
      prefs.getString(_updateCheckedKey) ?? '',
    );
    if (checkedAt != null &&
        DateTime.now().difference(checkedAt) < const Duration(hours: 12)) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    try {
      final result = await JmUpdateService.checkLatest();
      await prefs.setString(
        _updateCheckedKey,
        DateTime.now().toIso8601String(),
      );
      if (mounted && result.hasUpdate) {
        await showJmUpdateSheet(context, result, automatic: true);
      }
    } catch (_) {
      // 自动检查失败不打扰启动，用户仍可在“我的”里重试。
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= JmBreakpoints.expanded;
    final extendedRail = width >= JmBreakpoints.wide;
    final pages = IndexedStack(
      index: _index,
      children: List.generate(
        _pages.length,
        (index) => _visited.contains(index)
            ? TickerMode(
                enabled: index == _index,
                child: ExcludeSemantics(
                  excluding: index != _index,
                  child: _pages[index],
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _index != 0) _selectTab(0);
      },
      child: Scaffold(
        body: desktop
            ? Row(
                children: [
                  _DesktopRail(
                    index: _index,
                    items: JmRootShell.navigationItems,
                    extended: extendedRail,
                    onSelected: _selectTab,
                  ),
                  Expanded(child: JmContentFrame(child: pages)),
                ],
              )
            : pages,
        bottomNavigationBar: desktop
            ? null
            : JmAppBottomBar(
                index: _index,
                items: JmRootShell.navigationItems,
                onSelected: _selectTab,
              ),
      ),
    );
  }

  void _selectTab(int value) {
    if (value == _index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _index = value;
      _visited.add(value);
    });
  }
}

class JmAppBottomBar extends StatelessWidget {
  const JmAppBottomBar({
    super.key,
    required this.index,
    required this.items,
    required this.onSelected,
  });

  final int index;
  final List<(IconData, IconData, String)> items;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.42);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: dark ? 0.96 : 0.98),
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.18),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.28 : 0.05),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(items.length, (itemIndex) {
              final selected = itemIndex == index;
              final item = items[itemIndex];
              return Expanded(
                child: Semantics(
                  selected: selected,
                  button: true,
                  label: item.$3,
                  child: JmPressable(
                    key: ValueKey('jm-nav-item-$itemIndex'),
                    onTap: () => onSelected(itemIndex),
                    button: false,
                    pressedOpacity: 0.72,
                    child: Center(
                      child: AnimatedContainer(
                        key: ValueKey('jm-nav-surface-$itemIndex'),
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 5),
                        decoration: BoxDecoration(
                          color: selected
                              ? JmColors.accent.withValues(
                                  alpha: dark ? 0.16 : 0.1,
                                )
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              switchInCurve: Curves.easeOutCubic,
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                              child: Icon(
                                selected ? item.$2 : item.$1,
                                key: ValueKey<bool>(selected),
                                size: 22,
                                color: selected ? JmColors.accent : muted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              style: TextStyle(
                                fontSize: 10,
                                height: 1,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? theme.colorScheme.onSurface
                                    : muted,
                              ),
                              child: Text(item.$3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _DesktopRail extends StatelessWidget {
  const _DesktopRail({
    required this.index,
    required this.items,
    required this.extended,
    required this.onSelected,
  });

  final int index;
  final List<(IconData, IconData, String)> items;
  final bool extended;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.56);
    return SafeArea(
      right: false,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: extended ? 196 : 86,
        padding: EdgeInsets.fromLTRB(extended ? 16 : 10, 22, 10, 16),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(
            right: BorderSide(
              color: theme.dividerColor.withValues(alpha: 0.36),
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: extended ? 6 : 0),
              child: Row(
                mainAxisAlignment: extended
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.asset(
                      'assets/brand/jm_logo_72.png',
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                    ),
                  ),
                  if (extended) ...[
                    const SizedBox(width: 11),
                    const Text(
                      'JMora',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 34),
            for (var itemIndex = 0; itemIndex < items.length; itemIndex++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: (() {
                  final button = JmPressable(
                    onTap: () => onSelected(itemIndex),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 190),
                      height: 48,
                      padding: EdgeInsets.symmetric(
                        horizontal: extended ? 14 : 0,
                      ),
                      decoration: BoxDecoration(
                        color: itemIndex == index
                            ? JmColors.accent.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: extended
                            ? MainAxisAlignment.start
                            : MainAxisAlignment.center,
                        children: [
                          Icon(
                            itemIndex == index
                                ? items[itemIndex].$2
                                : items[itemIndex].$1,
                            size: 23,
                            color: itemIndex == index ? JmColors.accent : muted,
                          ),
                          if (extended) ...[
                            const SizedBox(width: 13),
                            Text(
                              items[itemIndex].$3,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: itemIndex == index
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: itemIndex == index
                                    ? theme.colorScheme.onSurface
                                    : muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                  return extended
                      ? button
                      : Tooltip(message: items[itemIndex].$3, child: button);
                })(),
              ),
            const Spacer(),
            if (extended)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'JMora ${JmAppMetadata.version}\n无广告漫画阅读器',
                  style: TextStyle(
                    color: muted.withValues(alpha: 0.72),
                    fontSize: 10,
                    height: 1.6,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
