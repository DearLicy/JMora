import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/auth/jm_preferences_controller.dart';
import 'package:jmora/jm/models/jm_extended_models.dart';
import 'package:jmora/jm/models/jm_models.dart';
import 'package:jmora/jm/pages/blog_reader_page.dart';
import 'package:jmora/jm/pages/novel_reader_page.dart';
import 'package:jmora/jm/pages/profile_page.dart';
import 'package:jmora/jm/pages/recent_reading_page.dart';
import 'package:jmora/jm/pages/reading_history_resume.dart';
import 'package:jmora/jm/services/jm_article_reader_store.dart';
import 'package:jmora/jm/services/jm_novel_reader_store.dart';
import 'package:jmora/jm/services/jm_video_history_store.dart';
import 'package:jmora/jm/theme/jm_theme.dart';

class _HistoryApi extends JmApi {
  @override
  String get imageHost => 'https://img.example';

  @override
  Future<JmNovelDetail> getNovel(String id) async {
    return JmNovelDetail(
      id: id,
      title: '统一历史小说',
      author: '测试作者',
      cover: '',
      description: '',
      tags: const [],
      chapters: const [
        JmNovelChapter(
          id: 'nc-1',
          title: '第一章',
          sort: 1,
          purchased: true,
          needBuy: false,
          needLogin: false,
          isNew: false,
        ),
        JmNovelChapter(
          id: 'nc-2',
          title: '第二章',
          sort: 2,
          purchased: true,
          needBuy: false,
          needLogin: false,
          isNew: false,
        ),
        JmNovelChapter(
          id: 'nc-3',
          title: '第三章',
          sort: 3,
          purchased: true,
          needBuy: false,
          needLogin: false,
          isNew: false,
        ),
      ],
      related: const [],
      views: 1,
      likes: 1,
      commentCount: 0,
      isFavorite: false,
      liked: false,
      status: 'Ongoing',
      updateAt: 0,
    );
  }

  @override
  Future<JmNovelChapterContent> getNovelChapter({
    required String novelId,
    required String chapterId,
  }) async {
    return JmNovelChapterContent(
      id: chapterId,
      novelId: novelId,
      title: '统一历史章节',
      contentHtml: List<String>.generate(
        40,
        (index) => '<p>小说正文第 ${index + 1} 段，用于统一阅读历史测试。</p>',
      ).join(),
    );
  }

  @override
  Future<JmBlog> getBlog(String id) async {
    return JmBlog(
      id: id,
      title: '统一历史专栏',
      author: 'JM 编辑部',
      avatar: '',
      cover: '',
      category: '夜宵食堂',
      tags: const ['历史'],
      contentHtml: List<String>.generate(
        36,
        (index) => '<p>专栏正文第 ${index + 1} 段，用于统一阅读历史测试。</p>',
      ).join(),
      date: '2026-12-06',
      views: 2,
      comments: 0,
      likes: 1,
    );
  }
}

JmReadingPosition _entry(
  JmReadingKind kind, {
  String id = 'content-1',
  String readId = '',
  String title = '测试内容',
  int timestamp = 1,
  double progress = 0.25,
}) {
  return JmReadingPosition(
    kind: kind,
    albumId: id,
    readId: readId,
    chapterTitle: kind == JmReadingKind.comic
        ? '第一话'
        : kind == JmReadingKind.novel
        ? '第二章'
        : '',
    albumTitle: title,
    coverUrl: '',
    page: kind == JmReadingKind.comic
        ? 4
        : kind == JmReadingKind.novel
        ? 2
        : 1,
    progress: progress,
    updatedAt: timestamp,
  );
}

Future<JmAppController> _controllerFor(
  JmApi api, {
  bool reset = true,
  Map<String, Object> initialValues = const {},
}) async {
  if (reset) SharedPreferences.setMockInitialValues(initialValues);
  final preferences = await SharedPreferences.getInstance();
  return JmAppController(preferences, api);
}

Future<void> _pumpPage(
  WidgetTester tester,
  Widget page,
  JmAppController controller, {
  Size size = const Size(390, 844),
  double textScale = 1,
  List<ChangeNotifierProvider<ChangeNotifier>> extraProviders = const [],
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<JmAppController>.value(value: controller),
        ...extraProviders,
      ],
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
        home: page,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 380));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('legacy comic history migrates and all kinds round-trip', () {
    final legacy = JmReadingPosition.fromJson({
      'albumId': '350234',
      'readId': 'series-1',
      'chapterTitle': '第一话',
      'albumTitle': '旧漫画',
      'coverUrl': '',
      'page': 7,
      'updatedAt': 10,
    });
    expect(legacy.kind, JmReadingKind.comic);
    expect(legacy.progress, 0);
    expect(legacy.progressLabel, '第一话 · 第 7 页');

    final novel = _entry(
      JmReadingKind.novel,
      readId: 'nc-2',
    ).copyWith(progress: 0.64);
    final restored = JmReadingPosition.fromJson(novel.toJson());
    expect(restored.kind, JmReadingKind.novel);
    expect(restored.progress, 0.64);
    expect(restored.progressLabel, '第二章 · 64%');
  });

  test('controller unifies, deduplicates and persists reading kinds', () async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    await controller.saveReadingEntry(
      _entry(JmReadingKind.comic, id: 'comic-1', readId: 'read-1'),
    );
    await controller.saveReadingEntry(
      _entry(JmReadingKind.novel, id: 'novel-1', readId: 'nc-2', timestamp: 2),
    );
    await controller.saveReadingEntry(
      _entry(JmReadingKind.article, id: 'blog-1', timestamp: 3),
    );
    expect(controller.readingHistory.map((item) => item.kind), [
      JmReadingKind.article,
      JmReadingKind.novel,
      JmReadingKind.comic,
    ]);

    await controller.saveReadingEntry(
      _entry(
        JmReadingKind.comic,
        id: 'comic-1',
        readId: 'read-1',
        timestamp: 4,
      ),
    );
    expect(controller.readingHistory, hasLength(3));
    expect(controller.readingHistory.first.kind, JmReadingKind.comic);

    final preferences = await SharedPreferences.getInstance();
    final restored = JmAppController(preferences, api);
    expect(restored.readingHistory, hasLength(3));
    expect(restored.readingHistory.first.kind, JmReadingKind.comic);
  });

  test('removing and clearing history clears module progress stores', () async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    const novelStore = JmNovelReaderStore();
    const articleStore = JmArticleReaderStore();
    await novelStore.saveProgress(
      const JmNovelReaderProgress(
        novelId: 'novel-1',
        chapterId: 'nc-2',
        chapterIndex: 1,
        scrollFraction: 0.5,
        updatedAt: 1,
      ),
    );
    await articleStore.saveProgress(
      const JmArticleReaderProgress(
        blogId: 'blog-1',
        scrollFraction: 0.4,
        updatedAt: 1,
      ),
    );
    await controller.saveReadingEntry(
      _entry(JmReadingKind.novel, id: 'novel-1', readId: 'nc-2'),
    );
    await controller.saveReadingEntry(
      _entry(JmReadingKind.article, id: 'blog-1', timestamp: 2),
    );

    await controller.removeReadingEntry(controller.readingHistory.first);
    expect(await articleStore.readProgress('blog-1'), isNull);
    expect(controller.readingHistory.single.kind, JmReadingKind.novel);

    await controller.clearReadingHistory();
    expect(await novelStore.readProgress('novel-1'), isNull);
    expect(controller.readingHistory, isEmpty);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('jm_reading_history_v1'), isNull);
  });

  testWidgets('novel reader writes unified history', (tester) async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    final novel = await api.getNovel('history-novel');
    await _pumpPage(
      tester,
      JmNovelReaderPage(
        novel: novel,
        initialChapterIndex: 1,
        resumeSavedPosition: false,
      ),
      controller,
    );
    await tester.pumpAndSettle();

    final entry = controller.readingHistory.single;
    expect(entry.kind, JmReadingKind.novel);
    expect(entry.albumId, 'history-novel');
    expect(entry.readId, 'nc-2');
    expect(tester.takeException(), isNull);
  });

  testWidgets('article reader writes unified history', (tester) async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    const placeholder = JmBlog(
      id: 'history-blog',
      title: '统一历史专栏',
      author: '',
      avatar: '',
      cover: '',
      category: '',
      tags: [],
      contentHtml: '',
      date: '',
      views: 0,
      comments: 0,
      likes: 0,
    );
    await _pumpPage(
      tester,
      const JmBlogDetailPage(blog: placeholder, galleryPreloadImages: false),
      controller,
    );
    await tester.pumpAndSettle();

    final entry = controller.readingHistory.single;
    expect(entry.kind, JmReadingKind.article);
    expect(entry.albumId, 'history-blog');
    expect(entry.displayTitle, '统一历史专栏');
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel history updates scroll progress when leaving reader', (
    tester,
  ) async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    final novel = await api.getNovel('progress-novel');
    await _pumpPage(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              key: const ValueKey('open-novel-reader'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      JmNovelReaderPage(novel: novel, initialChapterIndex: 0),
                ),
              ),
              child: const Text('打开小说'),
            ),
          ),
        ),
      ),
      controller,
    );
    await tester.tap(find.byKey(const ValueKey('open-novel-reader')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.drag(
      find.byKey(const ValueKey('jm-novel-reader-scroll')),
      const Offset(0, -520),
    );
    await tester.pump(const Duration(milliseconds: 650));
    await tester.tap(find.byKey(const ValueKey('jm-novel-reader-back')));
    await tester.pumpAndSettle();

    expect(controller.readingHistory.single.progress, greaterThan(0.02));
    expect(tester.takeException(), isNull);
  });

  testWidgets('article history updates scroll progress when leaving reader', (
    tester,
  ) async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    const placeholder = JmBlog(
      id: 'progress-blog',
      title: '进度专栏',
      author: '',
      avatar: '',
      cover: '',
      category: '',
      tags: [],
      contentHtml: '',
      date: '',
      views: 0,
      comments: 0,
      likes: 0,
    );
    await _pumpPage(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              key: const ValueKey('open-article-reader'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const JmBlogDetailPage(
                    blog: placeholder,
                    galleryPreloadImages: false,
                  ),
                ),
              ),
              child: const Text('打开专栏'),
            ),
          ),
        ),
      ),
      controller,
    );
    await tester.tap(find.byKey(const ValueKey('open-article-reader')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.drag(
      find.byKey(const ValueKey('jm-article-scroll')),
      const Offset(0, -520),
    );
    await tester.pump(const Duration(milliseconds: 650));
    await tester.tap(find.byKey(const ValueKey('jm-article-back')));
    await tester.pumpAndSettle();

    expect(controller.readingHistory.single.progress, greaterThan(0.02));
    expect(tester.takeException(), isNull);
  });

  testWidgets('recent reading renders all kinds and opens article history', (
    tester,
  ) async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    await controller.saveReadingEntry(
      _entry(JmReadingKind.comic, id: 'comic-1', readId: 'read-1'),
    );
    await controller.saveReadingEntry(
      _entry(
        JmReadingKind.novel,
        id: 'novel-1',
        readId: 'nc-2',
        title: '统一历史小说',
        timestamp: 2,
      ),
    );
    await controller.saveReadingEntry(
      _entry(
        JmReadingKind.article,
        id: 'blog-1',
        title: '统一历史专栏',
        timestamp: 3,
      ),
    );
    await _pumpPage(tester, const JmRecentReadingPage(), controller);
    await tester.pumpAndSettle();

    expect(find.text('漫画'), findsOneWidget);
    expect(find.text('小说'), findsOneWidget);
    expect(find.text('专栏'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('jm-reading-history-article:blog-1')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.byType(JmBlogDetailPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared history opener restores the saved novel chapter', (
    tester,
  ) async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    final entry = _entry(
      JmReadingKind.novel,
      id: 'novel-2',
      readId: 'nc-3',
      title: '统一历史小说',
    );
    await controller.saveReadingEntry(entry);
    await _pumpPage(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              key: const ValueKey('open-history'),
              onPressed: () => openJmReadingHistoryEntry(context, entry),
              child: const Text('继续阅读'),
            ),
          ),
        ),
      ),
      controller,
    );
    await tester.tap(find.byKey(const ValueKey('open-history')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));

    final reader = tester.widget<JmNovelReaderPage>(
      find.byType(JmNovelReaderPage),
    );
    expect(reader.initialChapterIndex, 2);
    expect(reader.resumeSavedPosition, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guest profile recent tab exposes local history', (tester) async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    await controller.saveReadingEntry(
      _entry(
        JmReadingKind.novel,
        id: 'novel-guest',
        readId: 'nc-2',
        title: '游客本地小说',
      ),
    );
    final preferences = JmPreferencesController(controller.preferences);
    await _pumpPage(
      tester,
      const JmProfilePage(),
      controller,
      extraProviders: [
        ChangeNotifierProvider<JmPreferencesController>.value(
          value: preferences,
        ),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('最近阅读').last);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('jm-profile-history-novel:novel-guest')),
      findsOneWidget,
    );
    expect(find.text('登录后显示你的漫画库'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guest profile video tab exposes local viewing history', (
    tester,
  ) async {
    final entry = JmVideoHistoryEntry(
      contentId: 'video-profile',
      title: '游客最近观看',
      poster: '',
      videoType: 'video',
      position: const Duration(seconds: 45),
      duration: const Duration(minutes: 2),
      updatedAt: 1,
    );
    final api = _HistoryApi();
    final controller = await _controllerFor(
      api,
      initialValues: {
        JmVideoHistoryStore.storageKey: jsonEncode([entry.toJson()]),
      },
    );
    final preferences = JmPreferencesController(controller.preferences);
    await _pumpPage(
      tester,
      const JmProfilePage(),
      controller,
      size: const Size(320, 568),
      textScale: 1.4,
      extraProviders: [
        ChangeNotifierProvider<JmPreferencesController>.value(
          value: preferences,
        ),
      ],
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const PageStorageKey<String>('jm-profile-scroll-v2-false')),
      const Offset(0, -360),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('最近观看'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('jm-movie-history-video-profile')),
      findsOneWidget,
    );
    expect(find.text('游客最近观看'), findsOneWidget);
    expect(find.text('登录后显示你的漫画库'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.byKey(const ValueKey('jm-movie-history-remove-video-profile')),
    );
    await tester.pumpAndSettle();
    expect(find.text('还没有观看记录'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recent reading remains usable on compact large-text phone', (
    tester,
  ) async {
    final api = _HistoryApi();
    final controller = await _controllerFor(api);
    await controller.saveReadingEntry(
      _entry(JmReadingKind.comic, id: 'comic-1', readId: 'read-1'),
    );
    await controller.saveReadingEntry(
      _entry(
        JmReadingKind.novel,
        id: 'novel-1',
        readId: 'nc-2',
        title: '很长的小说标题用于检查紧凑屏换行',
        timestamp: 2,
      ),
    );
    await controller.saveReadingEntry(
      _entry(
        JmReadingKind.article,
        id: 'blog-1',
        title: '很长的专栏标题用于检查紧凑屏换行',
        timestamp: 3,
      ),
    );
    await _pumpPage(
      tester,
      const JmRecentReadingPage(),
      controller,
      size: const Size(320, 568),
      textScale: 1.6,
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('jm-reading-history-article:blog-1')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test(
    'history restore ignores malformed records and sorts newest first',
    () async {
      SharedPreferences.setMockInitialValues({
        'jm_reading_history_v1': jsonEncode([
          {
            'albumId': 'old-comic',
            'readId': 'read-old',
            'chapterTitle': '旧章',
            'albumTitle': '旧漫画',
            'page': 2,
            'updatedAt': 5,
          },
          _entry(JmReadingKind.article, id: 'new-blog', timestamp: 9).toJson(),
          {'albumId': '', 'updatedAt': 99},
        ]),
      });
      final preferences = await SharedPreferences.getInstance();
      final controller = JmAppController(preferences, _HistoryApi());
      expect(controller.readingHistory, hasLength(2));
      expect(controller.readingHistory.first.kind, JmReadingKind.article);
      expect(controller.readingHistory.last.kind, JmReadingKind.comic);
    },
  );
}
