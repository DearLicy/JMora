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
  const JmRootShell({
    super.key,
    this.initialIndex = 0,
    this.enableStartupChecks = true,
  });

  final int initialIndex;
  final bool enableStartupChecks;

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

  late int _index;
  late final Set<int> _visited;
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
    _index = widget.initialIndex.clamp(0, _pages.length - 1);
    _visited = {_index};
    WidgetsBinding.instance.addObserver(this);
    if (widget.enableStartupChecks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_runStartupChecks());
      });
    }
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
    final pages = ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: List.generate(_pages.length, (index) {
          if (!_visited.contains(index)) return const SizedBox.shrink();
          final selected = index == _index;
          return IgnorePointer(
            ignoring: !selected,
            child: TickerMode(
              enabled: selected,
              child: ExcludeSemantics(
                excluding: !selected,
                child: AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: AnimatedSlide(
                    offset: selected
                        ? Offset.zero
                        : Offset(index < _index ? -0.012 : 0.012, 0),
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: _pages[index],
                  ),
                ),
              ),
            ),
          );
        }),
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
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            height: 68,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(
                alpha: dark ? 0.94 : 0.96,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.34 : 0.1),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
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
                      borderRadius: BorderRadius.circular(18),
                      button: false,
                      pressedOpacity: 0.74,
                      child: AnimatedContainer(
                        key: ValueKey('jm-nav-surface-$itemIndex'),
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        decoration: BoxDecoration(
                          color: selected
                              ? theme.colorScheme.surfaceContainerHigh
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              selected ? item.$2 : item.$1,
                              size: 21,
                              color: selected ? JmColors.accent : muted,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.$3,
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
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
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
        width: extended ? 224 : 84,
        padding: EdgeInsets.fromLTRB(extended ? 18 : 10, 24, 10, 18),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          border: Border(
            right: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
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
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/brand/jm_logo_72.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                  ),
                  if (extended) ...[
                    const SizedBox(width: 12),
                    const Text(
                      'JMora',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 36),
            for (var itemIndex = 0; itemIndex < items.length; itemIndex++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: (() {
                  final button = JmPressable(
                    onTap: () => onSelected(itemIndex),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 190),
                      height: 50,
                      padding: EdgeInsets.symmetric(
                        horizontal: extended ? 14 : 0,
                      ),
                      decoration: BoxDecoration(
                        color: itemIndex == index
                            ? theme.colorScheme.surface
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(17),
                        border: itemIndex == index
                            ? Border.all(
                                color: theme.colorScheme.outlineVariant
                                    .withValues(alpha: 0.7),
                              )
                            : null,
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
