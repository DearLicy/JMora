import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/auth/jm_preferences_controller.dart';
import 'package:jmora/jm/pages/profile_page.dart';
import 'package:jmora/jm/pages/settings_page.dart';
import 'package:jmora/jm/services/jm_announcement_service.dart';
import 'package:jmora/jm/theme/jm_theme.dart';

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
  testWidgets('profile page is usable at phone width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _buildTestApp(const JmProfilePage()));
    await tester.pumpAndSettle();

    expect(find.text('我的'), findsOneWidget);
    expect(find.text('登录 JM 账号'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -520));
    await tester.pumpAndSettle();
    expect(find.text('设置与偏好'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile page adapts to desktop width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _buildTestApp(const JmProfilePage()));
    await tester.pumpAndSettle();

    expect(find.text('登录后可用'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -520));
    await tester.pumpAndSettle();
    expect(find.text('JM 全部功能'), findsOneWidget);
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
