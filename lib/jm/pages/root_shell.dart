import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/jm_announcement_service.dart';
import '../services/jm_update_service.dart';
import '../theme/jm_theme.dart';
import 'announcement_sheet.dart';
import 'category_page.dart';
import 'home_page.dart';
import 'library_page.dart';
import 'profile_page.dart';
import 'search_page.dart';
import 'update_sheet.dart';

class JmRootShell extends StatefulWidget {
  const JmRootShell({super.key});

  @override
  State<JmRootShell> createState() => _JmRootShellState();
}

class _JmRootShellState extends State<JmRootShell> with WidgetsBindingObserver {
  static const _updateCheckedKey = 'jmora.update.last_checked.v1';

  int _index = 0;
  bool _startupChecksRunning = false;
  bool _announcementSheetOpen = false;
  String? _pendingAnnouncementId;

  static const _pages = <Widget>[
    JmHomePage(),
    JmCategoryPage(),
    JmSearchPage(),
    JmLibraryPage(),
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
      await _refreshAnnouncements(force: true);
      if (!mounted) return;
      await _maybeCheckUpdate();
    } finally {
      _startupChecksRunning = false;
      if (mounted) {
        final pending = _pendingAnnouncementId;
        if (pending != null) {
          _pendingAnnouncementId = null;
          unawaited(_maybeShowAnnouncement(requestedId: pending));
        } else {
          unawaited(_maybeShowAnnouncement());
        }
      }
    }
  }

  Future<void> _refreshAnnouncementsOnResume() async {
    if (!mounted) return;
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
    final theme = Theme.of(context);
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor.withValues(alpha: 0.96),
          border: Border(
            top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.55)),
          ),
        ),
        child: NavigationBar(
          height: 70,
          selectedIndex: _index,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          indicatorColor: JmColors.accent.withValues(alpha: 0.14),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (value) {
            if (value == _index) return;
            HapticFeedback.selectionClick();
            setState(() => _index = value);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: JmColors.accent),
              label: '首页',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(
                Icons.grid_view_rounded,
                color: JmColors.accent,
              ),
              label: '分类',
            ),
            NavigationDestination(
              icon: Icon(Icons.search_rounded),
              selectedIcon: Icon(Icons.search_rounded, color: JmColors.accent),
              label: '搜索',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border_rounded),
              selectedIcon: Icon(
                Icons.bookmark_rounded,
                color: JmColors.accent,
              ),
              label: '书架',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: JmColors.accent),
              label: '我的',
            ),
          ],
        ),
      ),
    );
  }
}
