import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/auth/jm_preferences_controller.dart';
import 'package:jmora/jm/pages/home_page.dart';
import 'package:jmora/jm/pages/profile_page.dart';
import 'package:jmora/jm/pages/root_shell.dart';
import 'package:jmora/jm/pages/settings_page.dart';
import 'package:jmora/jm/services/jm_announcement_service.dart';
import 'package:jmora/jm/theme/jm_theme.dart';
import 'package:jmora/jm/widgets/jm_feature_strip.dart';

Future<Widget> _buildTestApp(Widget page) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final api = JmApi();
  final app = JmAppController(prefs, api);
  final theme = JmThemeController(prefs);
  final preferences = JmPreferencesController(prefs);
  final announcements = JmAnnouncementController(
    prefs,
    fetcher: (_) async => null,
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<JmAppController>.value(value: app),
      ChangeNotifierProvider<JmThemeController>.value(value: theme),
      ChangeNotifierProvider<JmPreferencesController>.value(value: preferences),
      ChangeNotifierProvider<JmAnnouncementController>.value(
        value: announcements,
      ),
    ],
    child: MaterialApp(theme: buildJmTheme(Brightness.light), home: page),
  );
}

void main() {
  testWidgets('root navigation keeps exactly four primary destinations', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.light),
        home: Scaffold(
          bottomNavigationBar: JmAppBottomBar(
            index: 0,
            items: JmRootShell.navigationItems,
            onSelected: (index) => selected = index,
          ),
        ),
      ),
    );

    expect(JmRootShell.navigationItems, hasLength(4));
    expect(find.text('首页'), findsOneWidget);
    expect(find.text('分类'), findsOneWidget);
    expect(find.text('影片'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);
    expect(find.text('搜索'), findsNothing);
    expect(find.text('书架'), findsNothing);
    expect(tester.getSize(find.byType(JmAppBottomBar)).height, lessThan(120));

    await tester.tap(find.byKey(const ValueKey('jm-nav-item-1')));
    expect(selected, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home header exposes search and message entries', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var openedSearch = false;
    var openedMessages = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.light),
        home: Scaffold(
          body: JmHomeHeader(
            onSearch: () => openedSearch = true,
            onMessages: () => openedMessages = true,
            unread: 2,
          ),
        ),
      ),
    );

    expect(find.text('JMora'), findsOneWidget);
    expect(find.text('搜索漫画、作者或 JM 号'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-home-search')));
    await tester.tap(find.byKey(const ValueKey('jm-home-messages')));
    expect(openedSearch, isTrue);
    expect(openedMessages, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home header and three shortcuts fit at phone width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.light),
        home: Scaffold(
          body: Column(
            children: [
              JmHomeHeader(onSearch: () {}, onMessages: () {}, unread: 0),
              const JmPrimaryShortcutStrip(),
            ],
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('jm-home-shortcut-weekly')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('jm-home-shortcut-community')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('jm-home-shortcut-tasks')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile page is usable at phone width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _buildTestApp(const JmProfilePage()));
    await tester.pumpAndSettle();

    expect(find.text('登录 JM 账号'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);
    expect(find.text('我的内容'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('常用服务'), 280);
    expect(find.text('常用服务'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('发现更多'), 280);
    expect(find.text('发现更多'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('root shell keeps profile content visible above floating bar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      await _buildTestApp(
        const JmRootShell(initialIndex: 3, enableStartupChecks: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('我的内容'), findsOneWidget);
    expect(find.text('我的'), findsWidgets);
    expect(tester.getSize(find.byType(JmAppBottomBar)).height, lessThan(120));
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile page adapts to desktop width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _buildTestApp(const JmProfilePage()));
    await tester.pumpAndSettle();

    expect(find.text('账号、内容库与阅读服务'), findsNothing);
    expect(find.text('登录后同步收藏和阅读进度'), findsOneWidget);
    expect(find.text('我的内容'), findsOneWidget);
    expect(find.text('常用服务'), findsOneWidget);
    expect(find.text('发现更多'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings page groups reader and data controls', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _buildTestApp(const JmSettingsPage()));
    await tester.pumpAndSettle();

    expect(find.text('外观与语言'), findsOneWidget);
    expect(find.text('阅读器'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('缓存与数据'), 280);
    expect(find.text('缓存与数据'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
