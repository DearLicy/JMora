import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/widgets/jm_command_palette.dart';

List<JmCommand> commands(int count) => List.generate(
  count,
  (index) => JmCommand(
    id: '$index',
    label: 'Command $index',
    group: 'Library',
    icon: Icons.book,
  ),
);

Future<void> openPalette(
  WidgetTester tester,
  List<JmCommand> items,
  ValueChanged<String?> onSelected,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              final result = await showJmCommandPalette(
                context,
                commands: items,
              );
              onSelected(result);
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  const searchKey = ValueKey('jm-command-search');

  testWidgets('search matches nonadjacent tokens and can be cleared', (
    tester,
  ) async {
    await openPalette(tester, commands(4), (_) {});
    await tester.enterText(find.byKey(searchKey), 'library  3');
    await tester.pumpAndSettle();
    expect(find.text('Command 3'), findsOneWidget);
    expect(find.text('Command 2'), findsNothing);

    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pumpAndSettle();
    expect(find.text('Command 2'), findsOneWidget);
  });

  testWidgets('keyboard selection stays visible, wraps and activates', (
    tester,
  ) async {
    String? selected;
    await openPalette(tester, commands(20), (value) => selected = value);
    final lastCommand = find.byKey(const ValueKey('jm-command-19'));
    expect(lastCommand.hitTestable(), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(lastCommand.hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, '19');
  });

  testWidgets('holding an arrow moves through commands', (tester) async {
    String? selected;
    await openPalette(tester, commands(8), (value) => selected = value);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, '3');
  });

  testWidgets('mobile search remains above keyboard and can submit', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? selected;
    await openPalette(tester, commands(4), (value) => selected = value);
    expect(tester.getBottomRight(find.byKey(searchKey)).dy, lessThan(500));
    await tester.enterText(find.byKey(searchKey), 'Command 2');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(selected, '2');
  });
}
