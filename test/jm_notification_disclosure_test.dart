import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/models/jm_models.dart';
import 'package:jmora/jm/pages/notifications_page.dart';
import 'package:jmora/jm/theme/jm_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _longBody =
    '第一行：这是一则模拟公告。<br>第二行：维护期间暂停部分功能。<br>'
    '第三行：草稿会暂时保留。<br>第四行：无需卸载客户端。<br>'
    '第五行：已完成的请求不受影响。<br>第六行：请勿重复提交。<br>'
    '第七行：恢复后可继续查看。<br>第八行：末尾的关键说明。';

const _longNotice = JmNotificationItem(
  id: 'test-long',
  type: 'system',
  title: '维护公告',
  content: _longBody,
  date: '',
  read: false,
);

class _NotificationFixtureApi extends JmApi {
  @override
  Future<JmNotificationPage> getNotifications({int page = 1}) async =>
      JmNotificationPage(
        unreadCount: 1,
        page: page,
        total: 2,
        items: const [
          _longNotice,
          JmNotificationItem(
            id: 'test-short',
            type: 'system',
            title: '简短公告',
            content: '已恢复。',
            date: '',
            read: true,
          ),
        ],
      );
}

void main() {
  testWidgets('long notifications can reveal their clipped final lines', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({
      'jm_user': jsonEncode({
        'uid': 'fixture-user',
        'username': '通知测试',
        'jwttoken': 'fixture-only',
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    final controller = JmAppController(prefs, _NotificationFixtureApi());
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<JmAppController>.value(
        value: controller,
        child: MaterialApp(
          theme: buildJmTheme(Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.45)),
            child: child!,
          ),
          home: const JmNotificationsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final body = find.text(_longNotice.plainContent);
    final initialHeight = tester.getSize(body).height;
    expect(tester.widget<Text>(body).maxLines, 6);
    final expand = find.bySemanticsLabel('展开全文');
    expect(expand, findsOneWidget); // The short card needs no action.
    await tester.tap(expand);
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(body).maxLines, isNull);
    expect(tester.getSize(body).height, greaterThan(initialHeight));
    final collapse = find.bySemanticsLabel('收起全文');
    await tester.ensureVisible(collapse);
    await tester.tap(collapse);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(body).maxLines, 6);
    expect(expand, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
