import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/models/jm_extended_models.dart';
import 'package:jmora/jm/pages/novel_pages.dart';
import 'package:jmora/jm/pages/novel_reader_page.dart';
import 'package:jmora/jm/services/jm_novel_reader_store.dart';
import 'package:jmora/jm/theme/jm_theme.dart';

class _NovelReaderApi extends JmApi {
  _NovelReaderApi({
    this.failuresRemaining = 0,
    this.emptyContent = false,
    this.paragraphCount = 8,
  });

  int failuresRemaining;
  bool emptyContent;
  int paragraphCount;
  final List<String> requestedChapterIds = [];

  @override
  Future<JmNovelChapterContent> getNovelChapter({
    required String novelId,
    required String chapterId,
  }) async {
    requestedChapterIds.add(chapterId);
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw const JmApiException('章节网络错误');
    }
    final content = emptyContent
        ? ''
        : List<String>.generate(
            paragraphCount,
            (index) => '<p>第 ${index + 1} 段正文，风从窗边经过，故事继续向前。</p>',
          ).join();
    return JmNovelChapterContent(
      id: chapterId,
      novelId: novelId,
      title: '章节 $chapterId',
      contentHtml: content,
    );
  }

  @override
  Future<JmNovelDetail> getNovel(String id) async => _novelDetail();
}

const _chapters = <JmNovelChapter>[
  JmNovelChapter(
    id: 'chapter-1',
    title: '第一章 风起',
    sort: 1,
    purchased: true,
    needBuy: false,
    needLogin: false,
    isNew: false,
  ),
  JmNovelChapter(
    id: 'chapter-2',
    title: '第二章 夜行',
    sort: 2,
    purchased: false,
    needBuy: true,
    needLogin: false,
    isNew: true,
  ),
  JmNovelChapter(
    id: 'chapter-3',
    title: '第三章 回声',
    sort: 3,
    purchased: true,
    needBuy: false,
    needLogin: false,
    isNew: false,
  ),
  JmNovelChapter(
    id: 'chapter-4',
    title: '第四章 归途',
    sort: 4,
    purchased: true,
    needBuy: false,
    needLogin: false,
    isNew: false,
  ),
];

JmNovelDetail _novelDetail({List<JmNovelChapter> chapters = _chapters}) {
  return JmNovelDetail(
    id: 'novel-1',
    title: '长篇测试小说',
    author: '测试作者',
    cover: '',
    description: '用于验证原生小说阅读器。',
    tags: const ['校园'],
    chapters: chapters,
    related: const [],
    views: 120,
    likes: 12,
    commentCount: 3,
    isFavorite: false,
    liked: false,
    status: 'Ongoing',
    updateAt: 0,
  );
}

Future<JmAppController> _controllerFor(
  JmApi api, {
  Map<String, Object> initialValues = const {},
  bool resetPreferences = true,
}) async {
  if (resetPreferences) SharedPreferences.setMockInitialValues(initialValues);
  final preferences = await SharedPreferences.getInstance();
  return JmAppController(preferences, api);
}

Future<void> _pumpReader(
  WidgetTester tester, {
  required _NovelReaderApi api,
  required JmNovelReaderStore store,
  JmNovelDetail? novel,
  int initialChapterIndex = 0,
  bool resumeSavedPosition = false,
  Size size = const Size(390, 844),
  double textScale = 1,
  Map<String, Object> initialValues = const {},
  bool resetPreferences = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final controller = await _controllerFor(
    api,
    initialValues: initialValues,
    resetPreferences: resetPreferences,
  );
  await tester.pumpWidget(
    ChangeNotifierProvider<JmAppController>.value(
      value: controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildJmTheme(Brightness.light),
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              size: size,
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          );
        },
        home: JmNovelReaderPage(
          key: ValueKey('novel-reader-${size.width}-${size.height}'),
          novel: novel ?? _novelDetail(),
          initialChapterIndex: initialChapterIndex,
          resumeSavedPosition: resumeSavedPosition,
          store: store,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 280));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'novel progress and reader settings persist with clamped values',
    () async {
      const store = JmNovelReaderStore();
      await store.saveProgress(
        const JmNovelReaderProgress(
          novelId: 'novel-1',
          chapterId: 'chapter-3',
          chapterIndex: 2,
          scrollFraction: 1.4,
          updatedAt: 12,
        ),
      );
      final progress = await store.readProgress('novel-1');
      expect(progress?.chapterId, 'chapter-3');
      expect(progress?.chapterIndex, 2);
      expect(progress?.scrollFraction, 1);

      await store.saveSettings(
        const JmNovelReaderSettings(
          fontSize: 99,
          lineHeight: 0.2,
          paragraphSpacing: -4,
          theme: JmNovelReaderTheme.dark,
        ),
      );
      final settings = await store.readSettings();
      expect(settings?.fontSize, 28);
      expect(settings?.lineHeight, 1.4);
      expect(settings?.paragraphSpacing, 0);
      expect(settings?.theme, JmNovelReaderTheme.dark);
    },
  );

  testWidgets('reader loads a chapter and exposes immersive controls', (
    tester,
  ) async {
    final api = _NovelReaderApi();
    const store = JmNovelReaderStore();
    await _pumpReader(tester, api: api, store: store);

    expect(api.requestedChapterIds, ['chapter-1']);
    expect(
      find.byKey(const ValueKey('jm-novel-reader-scroll')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('jm-novel-reader-chapter-title')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('jm-novel-reader-progress')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed chapter can be retried without losing the reader', (
    tester,
  ) async {
    final api = _NovelReaderApi(failuresRemaining: 1);
    const store = JmNovelReaderStore();
    await _pumpReader(tester, api: api, store: store);

    expect(find.text('章节没有加载成功'), findsOneWidget);
    expect(api.requestedChapterIds, ['chapter-1']);
    await tester.tap(find.byKey(const ValueKey('jm-novel-reader-retry')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));
    expect(api.requestedChapterIds, ['chapter-1', 'chapter-1']);
    expect(
      find.byKey(const ValueKey('jm-novel-reader-scroll')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty chapter keeps retry and catalog actions available', (
    tester,
  ) async {
    final api = _NovelReaderApi(emptyContent: true);
    const store = JmNovelReaderStore();
    await _pumpReader(tester, api: api, store: store);

    expect(find.text('这一章暂时没有正文'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('jm-novel-reader-empty-retry')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('jm-novel-reader-empty-catalog')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog marks locked chapters and switches readable chapters', (
    tester,
  ) async {
    final api = _NovelReaderApi();
    const store = JmNovelReaderStore();
    await _pumpReader(tester, api: api, store: store);

    await tester.tap(find.byKey(const ValueKey('jm-novel-reader-catalog')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-novel-catalog-sheet')),
      findsOneWidget,
    );
    expect(find.text('正在阅读'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('jm-novel-chapter-lock-1')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('jm-novel-chapter-1')));
    await tester.pumpAndSettle();
    expect(api.requestedChapterIds, ['chapter-1']);
    expect(
      find.byKey(const ValueKey('jm-novel-catalog-sheet')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('jm-novel-catalog-notice')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('jm-novel-chapter-2')));
    await tester.pumpAndSettle();
    expect(api.requestedChapterIds, ['chapter-1', 'chapter-3']);
    expect(find.byKey(const ValueKey('jm-novel-catalog-sheet')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chapter controls respect first and last chapter boundaries', (
    tester,
  ) async {
    final api = _NovelReaderApi();
    const store = JmNovelReaderStore();
    await _pumpReader(tester, api: api, store: store, initialChapterIndex: 3);

    expect(api.requestedChapterIds, ['chapter-4']);
    await tester.tap(find.byKey(const ValueKey('jm-novel-reader-next')));
    await tester.pump();
    expect(api.requestedChapterIds, ['chapter-4']);

    await tester.tap(find.byKey(const ValueKey('jm-novel-reader-prev')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));
    expect(api.requestedChapterIds, ['chapter-4', 'chapter-3']);

    await tester.tap(find.byKey(const ValueKey('jm-novel-reader-prev')));
    await tester.pumpAndSettle();
    expect(api.requestedChapterIds, ['chapter-4', 'chapter-3']);
    expect(find.text('该章节需要在官方渠道购买后阅读'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader settings preview, commit and survive reopen', (
    tester,
  ) async {
    final api = _NovelReaderApi();
    const store = JmNovelReaderStore();
    await _pumpReader(tester, api: api, store: store);

    await tester.tap(find.byKey(const ValueKey('jm-novel-reader-settings')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-novel-reader-settings-sheet')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('jm-novel-theme-dark')));
    await tester.pump();
    await tester.drag(
      find.byKey(const ValueKey('jm-novel-font-size-slider')),
      const Offset(70, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final settings = await store.readSettings();
    expect(settings?.theme, JmNovelReaderTheme.dark);
    expect(settings?.fontSize, greaterThan(18));

    await tester.tap(find.byKey(const ValueKey('jm-novel-settings-close')));
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, const Color(0xFF101012));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'settings sheet remains scrollable on a compact large-text phone',
    (tester) async {
      final api = _NovelReaderApi();
      const store = JmNovelReaderStore();
      await _pumpReader(
        tester,
        api: api,
        store: store,
        size: const Size(320, 568),
        textScale: 1.6,
      );

      await tester.tap(find.byKey(const ValueKey('jm-novel-reader-settings')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('jm-novel-reader-settings-sheet')),
        findsOneWidget,
      );
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -260),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('jm-novel-paragraph-spacing-slider')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('saved chapter and scroll fraction are restored', (tester) async {
    final api = _NovelReaderApi(paragraphCount: 120);
    const store = JmNovelReaderStore();
    await store.saveProgress(
      const JmNovelReaderProgress(
        novelId: 'novel-1',
        chapterId: 'chapter-3',
        chapterIndex: 2,
        scrollFraction: 0.55,
        updatedAt: 1,
      ),
    );
    await _pumpReader(
      tester,
      api: api,
      store: store,
      initialChapterIndex: 0,
      resumeSavedPosition: true,
      resetPreferences: false,
    );
    await tester.pump(const Duration(milliseconds: 240));

    expect(api.requestedChapterIds, ['chapter-3']);
    final progress = tester.widget<LinearProgressIndicator>(
      find.byKey(const ValueKey('jm-novel-reader-progress')),
    );
    expect(progress.value, greaterThan(0.2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('scrolling saves chapter progress for the next session', (
    tester,
  ) async {
    final api = _NovelReaderApi(paragraphCount: 100);
    const store = JmNovelReaderStore();
    await _pumpReader(tester, api: api, store: store);

    await tester.drag(
      find.byKey(const ValueKey('jm-novel-reader-scroll')),
      const Offset(0, -520),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 620));
    final progress = await store.readProgress('novel-1');
    expect(progress?.chapterId, 'chapter-1');
    expect(progress?.scrollFraction, greaterThan(0.05));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the body hides and restores immersive controls', (
    tester,
  ) async {
    final api = _NovelReaderApi();
    const store = JmNovelReaderStore();
    await _pumpReader(tester, api: api, store: store);

    await tester.tapAt(const Offset(195, 360));
    await tester.pump(const Duration(milliseconds: 240));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('jm-novel-reader-top-opacity')),
          )
          .opacity,
      0,
    );
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('jm-novel-reader-bottom-opacity')),
          )
          .opacity,
      0,
    );

    await tester.tapAt(const Offset(195, 360));
    await tester.pump(const Duration(milliseconds: 240));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.byKey(const ValueKey('jm-novel-reader-top-opacity')),
          )
          .opacity,
      1,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('back button leaves the reader and preserves progress', (
    tester,
  ) async {
    final api = _NovelReaderApi(paragraphCount: 100);
    const store = JmNovelReaderStore();
    final controller = await _controllerFor(api);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider<JmAppController>.value(
        value: controller,
        child: MaterialApp(
          theme: buildJmTheme(Brightness.light),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  key: const ValueKey('open-novel-reader'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => JmNovelReaderPage(
                        novel: _novelDetail(),
                        initialChapterIndex: 0,
                        store: store,
                      ),
                    ),
                  ),
                  child: const Text('打开阅读器'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-novel-reader')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('jm-novel-reader-scroll')),
      const Offset(0, -460),
    );
    await tester.pump(const Duration(milliseconds: 620));
    await tester.tap(find.byKey(const ValueKey('jm-novel-reader-back')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('open-novel-reader')), findsOneWidget);
    final progress = await store.readProgress('novel-1');
    expect(progress?.chapterId, 'chapter-1');
    expect(progress?.scrollFraction, greaterThan(0.05));
    expect(tester.takeException(), isNull);
  });

  testWidgets('long catalog with enlarged text stays scrollable', (
    tester,
  ) async {
    final chapters = List<JmNovelChapter>.generate(
      240,
      (index) => JmNovelChapter(
        id: 'long-${index + 1}',
        title: '第 ${index + 1} 章 很长很长的章节标题',
        sort: index,
        purchased: true,
        needBuy: false,
        needLogin: false,
        isNew: index > 235,
      ),
    );
    final api = _NovelReaderApi();
    const store = JmNovelReaderStore();
    await _pumpReader(
      tester,
      api: api,
      store: store,
      novel: _novelDetail(chapters: chapters),
      initialChapterIndex: 180,
      size: const Size(320, 568),
      textScale: 1.6,
    );

    await tester.tap(find.byKey(const ValueKey('jm-novel-reader-catalog')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-novel-catalog-sheet')),
      findsOneWidget,
    );
    expect(find.textContaining('共 240 章'), findsOneWidget);
    await tester.fling(find.byType(ListView).last, const Offset(0, -500), 1000);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final config in const [
    (label: 'compact', size: Size(320, 568), scale: 1.6),
    (label: 'landscape', size: Size(844, 390), scale: 1.0),
    (label: 'desktop', size: Size(1440, 900), scale: 1.0),
  ]) {
    testWidgets('reader remains usable at ${config.label} size', (
      tester,
    ) async {
      final api = _NovelReaderApi(paragraphCount: 40);
      const store = JmNovelReaderStore();
      await _pumpReader(
        tester,
        api: api,
        store: store,
        size: config.size,
        textScale: config.scale,
      );

      expect(
        find.byKey(const ValueKey('jm-novel-reader-bottom-panel')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('jm-novel-reader-back')),
        findsOneWidget,
      );
      await tester.drag(
        find.byKey(const ValueKey('jm-novel-reader-scroll')),
        const Offset(0, -220),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('novel detail resumes the saved chapter and scroll position', (
    tester,
  ) async {
    final api = _NovelReaderApi();
    const store = JmNovelReaderStore();
    SharedPreferences.setMockInitialValues({});
    await store.saveProgress(
      const JmNovelReaderProgress(
        novelId: 'novel-1',
        chapterId: 'chapter-3',
        chapterIndex: 2,
        scrollFraction: 0.42,
        updatedAt: 1,
      ),
    );
    final preferences = await SharedPreferences.getInstance();
    final controller = JmAppController(preferences, api);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider<JmAppController>.value(
        value: controller,
        child: MaterialApp(
          theme: buildJmTheme(Brightness.light),
          home: JmNovelDetailPage(
            novel: JmNovelSummary(
              id: 'novel-1',
              title: '长篇测试小说',
              author: '测试作者',
              cover: '',
              description: '',
              tags: const [],
              likes: 12,
              views: 120,
              lastChapterTitle: '第三章 回声',
              updateAt: 0,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('继续阅读'), findsOneWidget);
    expect(find.text('共 4 章 · 上次读到 第三章 回声'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-novel-read')));
    await tester.pumpAndSettle();
    final reader = tester.widget<JmNovelReaderPage>(
      find.byType(JmNovelReaderPage),
    );
    expect(reader.initialChapterIndex, 2);
    expect(reader.resumeSavedPosition, isTrue);
    expect(tester.takeException(), isNull);
  });
}
