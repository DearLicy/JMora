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
import '../widgets/jm_command_palette.dart';
import '../widgets/jm_pressable.dart';
import 'announcements_page.dart';
import 'announcement_sheet.dart';
import 'category_page.dart';
import 'home_page.dart';
import 'movies_page.dart';
import 'notifications_page.dart';
import 'profile_page.dart';
import 'routes_sheet.dart';
import 'search_page.dart';
import 'settings_page.dart';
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

  static const _commands = <JmCommand>[
    JmCommand(
      id: 'tab-home',
      label: '首页',
      subtitle: '推荐、继续阅读与最近上新',
      group: '页面',
      icon: Icons.home_rounded,
      keywords: ['推荐', 'home'],
    ),
    JmCommand(
      id: 'tab-category',
      label: '分类',
      subtitle: '按分类、子分类和标签浏览',
      group: '页面',
      icon: Icons.grid_view_rounded,
      keywords: ['标签', 'category'],
    ),
    JmCommand(
      id: 'tab-movies',
      label: '影片',
      subtitle: '电影、视频与写真',
      group: '页面',
      icon: Icons.movie_rounded,
      keywords: ['电影', '视频', 'movie'],
    ),
    JmCommand(
      id: 'tab-profile',
      label: '我的',
      subtitle: '账号、收藏、历史和常用服务',
      group: '页面',
      icon: Icons.person_rounded,
      keywords: ['个人中心', '收藏', 'profile'],
    ),
    JmCommand(
      id: 'search',
      label: '搜索漫画',
      subtitle: '漫画名、作者、JM 号或热门标签',
      group: '服务',
      icon: Icons.search_rounded,
      keywords: ['查找', 'search'],
    ),
    JmCommand(
      id: 'notifications',
      label: '站内通知',
      subtitle: '查看回复、系统消息和未读通知',
      group: '服务',
      icon: Icons.notifications_rounded,
      keywords: ['消息', '未读'],
    ),
    JmCommand(
      id: 'settings',
      label: '设置',
      subtitle: '外观、阅读器、通知、缓存与账号',
      group: '服务',
      icon: Icons.tune_rounded,
      keywords: ['偏好', '主题', 'settings'],
    ),
    JmCommand(
      id: 'announcements',
      label: '公告中心',
      subtitle: '远程公告、活动与维护通知',
      group: '服务',
      icon: Icons.campaign_rounded,
      keywords: ['远程公告', '活动'],
    ),
    JmCommand(
      id: 'routes',
      label: '线路与图源',
      subtitle: '测速、自动选择线路与应用图源',
      group: '服务',
      icon: Icons.alt_route_rounded,
      keywords: ['测速', '图源', 'route'],
    ),
    JmCommand(
      id: 'shortcuts',
      label: '键盘快捷键',
      subtitle: '查看桌面导航、搜索和命令面板快捷键',
      group: '帮助',
      icon: Icons.keyboard_rounded,
      keywords: ['帮助', 'shortcut'],
    ),
  ];

  late int _index;
  late int _previousIndex;
  late final Set<int> _visited;
  final List<int> _tabHistory = [];
  bool _startupChecksRunning = false;
  bool _announcementSheetOpen = false;
  bool _commandPaletteOpen = false;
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
    _previousIndex = _index;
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
          return Offstage(
            key: ValueKey('jm-tab-page-$index'),
            offstage: !selected,
            child: TickerMode(
              enabled: selected,
              child: IgnorePointer(
                ignoring: !selected,
                child: ExcludeSemantics(
                  excluding: !selected,
                  child: _JmTabEntrance(
                    active: selected,
                    direction: index >= _previousIndex ? 1 : -1,
                    child: RepaintBoundary(child: _pages[index]),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
    return Focus(
      key: const ValueKey('jm-root-keyboard'),
      autofocus: true,
      onKeyEvent: _handleRootKey,
      child: PopScope(
        canPop: _index == 0 && _tabHistory.isEmpty,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _goBackInTabs();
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
                      onCommand: _openCommandPalette,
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
      ),
    );
  }

  KeyEventResult _handleRootKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    final commandPressed = keyboard.isControlPressed || keyboard.isMetaPressed;

    if (commandPressed) {
      if (event.logicalKey == LogicalKeyboardKey.keyK) {
        unawaited(_openCommandPalette());
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyF) {
        unawaited(_openSearch());
        return KeyEventResult.handled;
      }
      const tabKeys = <LogicalKeyboardKey>[
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.digit4,
      ];
      final tabIndex = tabKeys.indexOf(event.logicalKey);
      if (tabIndex >= 0) {
        _selectTab(tabIndex);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final isQuestion =
        event.logicalKey == LogicalKeyboardKey.question ||
        event.character == '?' ||
        (event.logicalKey == LogicalKeyboardKey.slash &&
            keyboard.isShiftPressed);
    if (isQuestion && !keyboard.isAltPressed && !_hasEditableFocus()) {
      unawaited(showJmShortcutHelp(context));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  bool _hasEditableFocus() {
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) return false;
    return focusContext.widget is EditableText ||
        focusContext.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  Future<void> _openCommandPalette() async {
    if (!mounted || _commandPaletteOpen) return;
    _commandPaletteOpen = true;
    final commandId = await showJmCommandPalette(context, commands: _commands);
    _commandPaletteOpen = false;
    if (!mounted || commandId == null) return;
    await _executeCommand(commandId);
  }

  Future<void> _executeCommand(String commandId) async {
    switch (commandId) {
      case 'tab-home':
        _selectTab(0);
        return;
      case 'tab-category':
        _selectTab(1);
        return;
      case 'tab-movies':
        _selectTab(2);
        return;
      case 'tab-profile':
        _selectTab(3);
        return;
      case 'search':
        await _openSearch();
        return;
      case 'notifications':
        await _pushPage(const JmNotificationsPage());
        return;
      case 'settings':
        await _pushPage(const JmSettingsPage());
        return;
      case 'announcements':
        await _pushPage(const JmAnnouncementsPage());
        return;
      case 'routes':
        if (mounted) await showJmRoutesSheet(context);
        return;
      case 'shortcuts':
        if (mounted) await showJmShortcutHelp(context);
        return;
    }
  }

  Future<void> _openSearch() => _pushPage(const JmSearchPage(standalone: true));

  Future<void> _pushPage(Widget page) {
    if (!mounted) return Future<void>.value();
    return Navigator.of(
      context,
    ).push<void>(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _selectTab(int value, {bool recordHistory = true}) {
    if (value == _index) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (recordHistory) {
        _tabHistory.add(_index);
        if (_tabHistory.length > 16) _tabHistory.removeAt(0);
      }
      _previousIndex = _index;
      _index = value;
      _visited.add(value);
    });
  }

  void _goBackInTabs() {
    if (_tabHistory.isNotEmpty) {
      final previous = _tabHistory.removeLast();
      _selectTab(previous, recordHistory: false);
      return;
    }
    if (_index != 0) _selectTab(0, recordHistory: false);
  }
}

class _JmTabEntrance extends StatefulWidget {
  const _JmTabEntrance({
    required this.active,
    required this.direction,
    required this.child,
  });

  final bool active;
  final int direction;
  final Widget child;

  @override
  State<_JmTabEntrance> createState() => _JmTabEntranceState();
}

class _JmTabEntranceState extends State<_JmTabEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 190),
  );
  late Animation<Offset> _offset;

  Animation<Offset> _buildOffset() {
    return Tween<Offset>(
      begin: Offset(0.012 * widget.direction, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void initState() {
    super.initState();
    _offset = _buildOffset();
    if (widget.active) _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant _JmTabEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.direction != widget.direction) {
      _offset = _buildOffset();
    }
    if (widget.active && !oldWidget.active) {
      _controller.forward(from: 0);
    } else if (!widget.active && oldWidget.active) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(position: _offset, child: widget.child);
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
    required this.onCommand,
  });

  final int index;
  final List<(IconData, IconData, String)> items;
  final bool extended;
  final ValueChanged<int> onSelected;
  final VoidCallback onCommand;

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
            const SizedBox(height: 24),
            Tooltip(
              message: '搜索与命令 (Ctrl/⌘ + K)',
              child: JmPressable(
                key: const ValueKey('jm-desktop-command'),
                onTap: onCommand,
                borderRadius: BorderRadius.circular(16),
                semanticLabel: '搜索与命令',
                child: Container(
                  height: 44,
                  padding: EdgeInsets.symmetric(horizontal: extended ? 12 : 0),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.76,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: extended
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_rounded, size: 19, color: muted),
                      if (extended) ...[
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            '搜索与命令',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            theme.platform == TargetPlatform.macOS ||
                                    theme.platform == TargetPlatform.iOS
                                ? '⌘K'
                                : 'Ctrl K',
                            style: TextStyle(
                              color: muted,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            for (var itemIndex = 0; itemIndex < items.length; itemIndex++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: (() {
                  final button = Semantics(
                    selected: itemIndex == index,
                    button: true,
                    label: items[itemIndex].$3,
                    child: JmPressable(
                      key: ValueKey('jm-desktop-nav-$itemIndex'),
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
                              color: itemIndex == index
                                  ? JmColors.accent
                                  : muted,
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
