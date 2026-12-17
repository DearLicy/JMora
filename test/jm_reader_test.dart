import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/auth/jm_preferences_controller.dart';
import 'package:jmora/jm/models/jm_models.dart';
import 'package:jmora/jm/pages/reader_page.dart';
import 'package:jmora/jm/theme/jm_theme.dart';

class _ReaderApi extends JmApi {
  _ReaderApi({this.failuresRemaining = 0, Map<String, JmReadData>? reads})
    : reads = reads ?? _defaultReads;

  int failuresRemaining;
  final Map<String, JmReadData> reads;
  final List<String> requestedIds = [];

  @override
  Future<JmReadData> getRead(String id) async {
    requestedIds.add(id);
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw const JmApiException('画页网络暂时不可用');
    }
    final read = reads[id];
    if (read == null) throw const JmApiException('没有找到这一话');
    return read;
  }

  @override
  Future<void> recordHistory(String albumId) async {}
}

const _chapters = <JmChapter>[
  JmChapter(id: 'read-2', name: '第二话', sort: 2),
  JmChapter(id: 'read-1', name: '第一话', sort: 1),
  JmChapter(id: 'read-3', name: '第三话', sort: 3),
];

const _defaultReads = <String, JmReadData>{
  'read-1': JmReadData(
    id: 'read-1',
    name: '第一话',
    scrambleId: '220980',
    totalPage: 5,
    images: [
      JmImagePage(page: 1, url: 'page-1'),
      JmImagePage(page: 2, url: 'page-2'),
      JmImagePage(page: 3, url: 'page-3'),
      JmImagePage(page: 4, url: 'page-4'),
      JmImagePage(page: 5, url: 'page-5'),
    ],
    seriesId: 'album-1',
  ),
  'read-2': JmReadData(
    id: 'read-2',
    name: '第二话',
    scrambleId: '220980',
    totalPage: 3,
    images: [
      JmImagePage(page: 1, url: 'second-page-1'),
      JmImagePage(page: 2, url: 'second-page-2'),
      JmImagePage(page: 3, url: 'second-page-3'),
    ],
    seriesId: 'album-1',
  ),
  'read-3': JmReadData(
    id: 'read-3',
    name: '第三话',
    scrambleId: '220980',
    totalPage: 2,
    images: [
      JmImagePage(page: 1, url: 'third-page-1'),
      JmImagePage(page: 2, url: 'third-page-2'),
    ],
    seriesId: 'album-1',
  ),
};

Widget _variableHeightImage(
  BuildContext context,
  JmImagePage image,
  BoxFit fit,
) {
  final height = switch (image.page) {
    1 => 760.0,
    2 => 160.0,
    3 => 680.0,
    4 => 220.0,
    _ => 720.0,
  };
  return SizedBox(
    key: ValueKey('reader-image-${image.page}'),
    height: height,
    child: ColoredBox(
      color: image.page.isEven
          ? const Color(0xFF202024)
          : const Color(0xFF2B2B31),
      child: Center(
        child: Text(
          '第 ${image.page} 页',
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    ),
  );
}

JmReaderTopBar _topBar(WidgetTester tester) =>
    tester.widget<JmReaderTopBar>(find.byType(JmReaderTopBar));

JmReaderBottomBar _bottomBar(WidgetTester tester) =>
    tester.widget<JmReaderBottomBar>(find.byType(JmReaderBottomBar));

bool _readerControlsHaveFocus(WidgetTester tester) {
  final bars = [
    tester.element(find.byType(JmReaderTopBar)),
    tester.element(find.byType(JmReaderBottomBar)),
  ];
  var focused = false;
  FocusManager.instance.primaryFocus?.context?.visitAncestorElements((element) {
    focused = bars.contains(element);
    return !focused;
  });
  return focused;
}

Future<JmPreferencesController> _pumpReader(
  WidgetTester tester, {
  _ReaderApi? api,
  String mode = 'vertical',
  int initialPage = 1,
  List<JmChapter> chapters = _chapters,
  Size size = const Size(390, 844),
  double textScale = 1,
  String readId = 'read-1',
  bool preloadImages = false,
  JmReaderPreloadImages? imagePreloader,
  bool openFromShelf = false,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({
    JmPreferenceKeys.readerMode: mode,
    JmPreferenceKeys.readerFitWidth: true,
    JmPreferenceKeys.readerTapToTurn: true,
    JmPreferenceKeys.preloadLimit: 6,
  });
  final sharedPreferences = await SharedPreferences.getInstance();
  final appController = JmAppController(sharedPreferences, api ?? _ReaderApi());
  final preferences = JmPreferencesController(sharedPreferences);
  final reader = JmReaderPage(
    key: UniqueKey(),
    readId: readId,
    albumId: 'album-1',
    title: chapters
        .firstWhere(
          (chapter) => chapter.id == readId,
          orElse: () => const JmChapter(id: 'read-1', name: '第一话', sort: 1),
        )
        .name,
    albumTitle: '用于阅读器测试的漫画',
    coverUrl: '',
    chapters: chapters,
    initialPage: initialPage,
    imageBuilder: _variableHeightImage,
    preloadImages: preloadImages,
    imagePreloader: imagePreloader,
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<JmAppController>.value(value: appController),
        ChangeNotifierProvider<JmPreferencesController>.value(
          value: preferences,
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildJmTheme(Brightness.dark),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: openFromShelf
            ? Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute<void>(builder: (_) => reader)),
                    child: const Text('从书架打开'),
                  ),
                ),
              )
            : reader,
      ),
    ),
  );
  if (openFromShelf) {
    await tester.tap(find.text('从书架打开'));
    await tester.pumpAndSettle();
  }
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 280));
  await tester.pumpAndSettle();
  return preferences;
}

void main() {
  testWidgets('reader restores an out-of-range page at the real last page', (
    tester,
  ) async {
    await _pumpReader(tester, initialPage: 99);

    expect(_topBar(tester).page, 5);
    expect(_topBar(tester).total, 5);
    expect(find.byKey(const ValueKey('reader-image-5')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('paged reader clamps an out-of-range restore before mounting', (
    tester,
  ) async {
    await _pumpReader(tester, mode: 'paged', initialPage: 99);

    expect(_topBar(tester).page, 5);
    final pageView = tester.widget<PageView>(find.byType(PageView));
    expect(pageView.controller?.page, closeTo(4, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader retries a failed chapter request', (tester) async {
    final api = _ReaderApi(failuresRemaining: 1);
    await _pumpReader(tester, api: api);

    expect(find.text('画页加载失败'), findsOneWidget);
    expect(find.text('重新加载'), findsOneWidget);
    await tester.tap(find.text('重新加载'));
    await tester.pumpAndSettle();

    expect(_topBar(tester).page, 1);
    expect(api.requestedIds, ['read-1', 'read-1']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mode switches keep the page and persist one preference', (
    tester,
  ) async {
    final preferences = await _pumpReader(tester, mode: 'vertical');
    expect(
      find.byKey(const ValueKey('jm-reader-vertical-list')),
      findsOneWidget,
    );

    tester
        .widget<Slider>(find.byKey(const ValueKey('jm-reader-progress')))
        .onChanged!(0.5);
    await tester.pumpAndSettle();
    final pageBeforeSwitch = _topBar(tester).page;
    expect(pageBeforeSwitch, 3);

    await tester.tap(find.byKey(const ValueKey('jm-reader-mode')));
    await tester.pumpAndSettle();
    expect(_bottomBar(tester).horizontal, isTrue);
    expect(_topBar(tester).page, pageBeforeSwitch);
    expect(preferences.readerMode, 'paged');
    expect(find.byType(PageView), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('jm-reader-mode')));
    await tester.pumpAndSettle();
    expect(_bottomBar(tester).horizontal, isFalse);
    expect(_topBar(tester).page, pageBeforeSwitch);
    expect(preferences.readerMode, 'vertical');
    expect(
      find.byKey(const ValueKey('jm-reader-vertical-list')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings mode and fit controls sync with the reader chrome', (
    tester,
  ) async {
    final preferences = await _pumpReader(tester, mode: 'vertical');
    await tester.tap(find.byKey(const ValueKey('jm-reader-settings')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('翻页'));
    await tester.pumpAndSettle();
    expect(_bottomBar(tester).horizontal, isTrue);
    expect(preferences.readerMode, 'paged');

    await tester.tap(find.text('适应高度'));
    await tester.pumpAndSettle();
    expect(preferences.readerFitWidth, isFalse);
    expect(_bottomBar(tester).fitWidth, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('paged swipe hands the exact page back to vertical scrolling', (
    tester,
  ) async {
    await _pumpReader(tester, mode: 'paged');
    await tester.drag(find.byType(PageView), const Offset(-330, 0));
    await tester.pumpAndSettle();
    expect(_topBar(tester).page, 2);

    await tester.tap(find.byKey(const ValueKey('jm-reader-mode')));
    await tester.pumpAndSettle();
    expect(_bottomBar(tester).horizontal, isFalse);
    expect(_topBar(tester).page, 2);
    expect(find.byKey(const ValueKey('reader-image-2')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('paged reader double tap zooms and page changes reset it', (
    tester,
  ) async {
    await _pumpReader(tester, mode: 'paged');
    final surface = find.byKey(const ValueKey('jm-reader-zoom-page-0'));
    final center = tester.getCenter(surface);

    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 280));
    expect(find.byKey(const ValueKey('jm-reader-zoom')), findsOneWidget);
    expect(find.text('2.5x'), findsOneWidget);
    expect(_topBar(tester).page, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(_topBar(tester).page, 2);
    expect(find.byKey(const ValueKey('jm-reader-zoom')), findsNothing);

    final nextSurface = find.byKey(const ValueKey('jm-reader-zoom-page-1'));
    final nextCenter = tester.getCenter(nextSurface);
    await tester.tapAt(nextCenter);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(nextCenter);
    await tester.pump(const Duration(milliseconds: 280));
    expect(find.text('2.5x'), findsOneWidget);

    await tester.tapAt(nextCenter);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(nextCenter);
    await tester.pump(const Duration(milliseconds: 280));
    expect(find.byKey(const ValueKey('jm-reader-zoom')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('single taps still turn pages after zoom surface is added', (
    tester,
  ) async {
    await _pumpReader(tester, mode: 'paged');
    final size = tester.getSize(
      find.byKey(const ValueKey('jm-reader-zoom-page-0')),
    );

    await tester.tapAt(Offset(size.width - 18, size.height / 2));
    await tester.pump(const Duration(milliseconds: 360));
    await tester.pumpAndSettle();
    expect(_topBar(tester).page, 2);

    await tester.tapAt(const Offset(24, 300));
    await tester.pump(const Duration(milliseconds: 360));
    await tester.pumpAndSettle();
    expect(_topBar(tester).page, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('paged reader supports pinch zoom and resets on mode switch', (
    tester,
  ) async {
    await _pumpReader(tester, mode: 'paged');
    final surface = find.byKey(const ValueKey('jm-reader-zoom-page-0'));
    final center = tester.getCenter(surface);
    final first = await tester.startGesture(
      center - const Offset(28, 0),
      pointer: 1,
    );
    final second = await tester.startGesture(
      center + const Offset(28, 0),
      pointer: 2,
    );
    await tester.pump();
    await first.moveTo(center - const Offset(90, 0));
    await second.moveTo(center + const Offset(90, 0));
    await tester.pump(const Duration(milliseconds: 80));
    await first.up();
    await second.up();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('jm-reader-zoom')), findsOneWidget);
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    expect(
      viewer.transformationController!.value.getMaxScaleOnAxis(),
      greaterThan(1.5),
    );

    await tester.tap(find.byKey(const ValueKey('jm-reader-mode')));
    await tester.pumpAndSettle();
    expect(_bottomBar(tester).horizontal, isFalse);
    expect(find.byKey(const ValueKey('jm-reader-zoom')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'vertical double tap opens a zoomable page and escape closes it',
    (tester) async {
      await _pumpReader(tester, mode: 'vertical');
      final page = find.byKey(const ValueKey('jm-reader-vertical-page-0'));
      final center = tester.getCenter(page);

      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey('jm-reader-focus-overlay')),
        findsOneWidget,
      );
      expect(find.text('第 1 / 5 页'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('jm-reader-focus-close')),
        findsOneWidget,
      );

      final surface = find.byKey(const ValueKey('jm-reader-focus-surface'));
      final surfaceCenter = tester.getCenter(surface);
      await tester.tapAt(surfaceCenter);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(surfaceCenter);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey('jm-reader-focus-zoom')),
        findsOneWidget,
      );
      expect(find.text('2.5x'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('jm-reader-focus-overlay')),
        findsNothing,
      );
      expect(find.byType(JmReaderPage), findsOneWidget);
      expect(_topBar(tester).page, 1);

      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey('jm-reader-focus-overlay')),
        findsOneWidget,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('jm-reader-focus-overlay')),
        findsNothing,
      );
      expect(find.byType(JmReaderPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('vertical focus layer closes from its native button', (
    tester,
  ) async {
    await _pumpReader(
      tester,
      mode: 'vertical',
      initialPage: 2,
      size: const Size(320, 568),
      textScale: 1.6,
    );
    final page = find.byKey(const ValueKey('jm-reader-vertical-page-1'));
    final rect = tester.getRect(page);
    final tapPoint = Offset(rect.center.dx, rect.bottom - 18);
    await tester.tapAt(tapPoint);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(tapPoint);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('第 2 / 5 页'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('jm-reader-focus-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('jm-reader-focus-overlay')), findsNothing);
    expect(
      find.byKey(const ValueKey('jm-reader-vertical-list')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('vertical page labels follow laid-out bounds, not scroll ratio', (
    tester,
  ) async {
    await _pumpReader(tester, mode: 'vertical');
    await tester.drag(
      find.byKey(const ValueKey('jm-reader-vertical-list')),
      const Offset(0, -780),
    );
    await tester.pumpAndSettle();

    // The short second page once with a 780px offset. A naive scroll-ratio
    // estimate lands on page 3 here, while the actual viewport starts in page 2.
    expect(_topBar(tester).page, 2);
    expect(find.byKey(const ValueKey('reader-image-2')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chapter buttons respect edges and replace the active chapter', (
    tester,
  ) async {
    final api = _ReaderApi();
    await _pumpReader(tester, api: api, mode: 'vertical');

    final previous = tester.widget<IconButton>(
      find.byKey(const ValueKey('jm-reader-previous-chapter')),
    );
    final next = tester.widget<IconButton>(
      find.byKey(const ValueKey('jm-reader-next-chapter')),
    );
    expect(previous.onPressed, isNull);
    expect(next.onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('jm-reader-next-chapter')));
    await tester.pumpAndSettle();
    expect(api.requestedIds, ['read-1', 'read-2']);
    expect(_topBar(tester).title, '第二话');
    expect(_topBar(tester).page, 1);
    expect(_topBar(tester).total, 3);

    final previousAfterSwitch = tester.widget<IconButton>(
      find.byKey(const ValueKey('jm-reader-previous-chapter')),
    );
    expect(previousAfterSwitch.onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'leaving an unavailable chapter preserves the last readable page',
    (tester) async {
      final api = _ReaderApi(reads: {'read-1': _defaultReads['read-1']!});
      await _pumpReader(
        tester,
        api: api,
        mode: 'paged',
        initialPage: 4,
        openFromShelf: true,
      );
      final controller = tester
          .element(find.byType(JmReaderPage))
          .read<JmAppController>();
      expect(controller.readingPositionFor('album-1')?.readId, 'read-1');
      expect(controller.readingPositionFor('album-1')?.page, 4);

      await tester.tap(find.byKey(const ValueKey('jm-reader-next-chapter')));
      await tester.pumpAndSettle();
      expect(find.text('画页加载失败'), findsOneWidget);
      expect(api.requestedIds, ['read-1', 'read-2']);

      await tester.tap(find.byKey(const ValueKey('jm-reader-back')));
      await tester.pumpAndSettle();
      expect(find.text('从书架打开'), findsOneWidget);

      final saved = controller.readingPositionFor('album-1');
      expect(saved?.readId, 'read-1');
      expect(saved?.page, 4);
      expect(saved?.progress, closeTo(0.8, 0.01));
      expect(controller.readingHistory.single.readId, 'read-1');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a first failed chapter does not create fake reading history', (
    tester,
  ) async {
    await _pumpReader(tester, api: _ReaderApi(reads: {}), openFromShelf: true);
    final controller = tester
        .element(find.byType(JmReaderPage))
        .read<JmAppController>();
    expect(find.text('画页加载失败'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('jm-reader-back')));
    await tester.pumpAndSettle();
    expect(find.text('从书架打开'), findsOneWidget);
    expect(controller.readingPositionFor('album-1'), isNull);
    expect(controller.readingHistory, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('near the chapter end the next chapter is prefetched once', (
    tester,
  ) async {
    final api = _ReaderApi();
    final preloaded = <String>[];
    await _pumpReader(
      tester,
      api: api,
      mode: 'paged',
      initialPage: 4,
      preloadImages: true,
      imagePreloader: (context, urls, limit) async {
        preloaded.addAll(urls);
      },
    );

    expect(api.requestedIds, containsAllInOrder(['read-1', 'read-2']));
    expect(preloaded, contains('second-page-1'));
    expect(preloaded, contains('second-page-2'));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(_topBar(tester).page, 5);
    expect(api.requestedIds.where((id) => id == 'read-2').length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop keyboard arrows and page keys navigate the reader', (
    tester,
  ) async {
    await _pumpReader(tester, mode: 'paged', size: const Size(1440, 900));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(_topBar(tester).page, 2);

    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expect(_topBar(tester).page, 3);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(_topBar(tester).page, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tab only reaches reader controls when they are visible', (
    tester,
  ) async {
    await _pumpReader(tester, mode: 'paged', size: const Size(320, 568));

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(_topBar(tester).visible, isFalse);
    expect(_bottomBar(tester).visible, isFalse);

    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_readerControlsHaveFocus(tester), isFalse);
    }

    // Browser traversal may leave the Flutter view at its last tab stop.
    // Re-enter the reader before exercising its scoped keyboard shortcut.
    Focus.of(tester.element(find.byType(PageView))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(
      _topBar(tester).visible,
      isTrue,
      reason: 'Space reveals top controls',
    );
    expect(
      _bottomBar(tester).visible,
      isTrue,
      reason: 'Space reveals bottom controls',
    );

    // Web may include the page itself in its tab order before the toolbar.
    for (var i = 0; i < 4 && !_readerControlsHaveFocus(tester); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(
      _readerControlsHaveFocus(tester),
      isTrue,
      reason: 'visible controls are reachable by Tab',
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(_topBar(tester).visible, isFalse);
    expect(_readerControlsHaveFocus(tester), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader stays usable in compact, landscape and desktop layouts', (
    tester,
  ) async {
    await _pumpReader(tester, size: const Size(320, 568), textScale: 1.6);
    expect(find.byKey(const ValueKey('jm-reader-back')), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-reader-mode')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('jm-reader-back'))).height,
      greaterThanOrEqualTo(40),
    );
    expect(tester.takeException(), isNull);

    await _pumpReader(tester, size: const Size(844, 390));
    expect(_bottomBar(tester).horizontal, isFalse);
    expect(tester.takeException(), isNull);

    await _pumpReader(tester, size: const Size(1440, 900), mode: 'paged');
    expect(_bottomBar(tester).horizontal, isTrue);
    expect(find.byType(PageView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
