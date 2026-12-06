import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/models/jm_extended_models.dart';
import 'package:jmora/jm/pages/blog_pages.dart';
import 'package:jmora/jm/pages/blog_reader_page.dart';
import 'package:jmora/jm/services/jm_article_content.dart';
import 'package:jmora/jm/services/jm_article_reader_store.dart';
import 'package:jmora/jm/theme/jm_theme.dart';

class _BlogApi extends JmApi {
  _BlogApi({
    this.detailFailures = 0,
    this.pageTwoFailures = 0,
    this.emptyDetail = false,
    this.longArticle = false,
  });

  int detailFailures;
  int pageTwoFailures;
  bool emptyDetail;
  bool longArticle;
  final List<String> requestedBlogIds = [];
  final List<int> requestedPages = [];

  @override
  String get imageHost => 'https://img.example';

  @override
  Future<JmBlog> getBlog(String id) async {
    requestedBlogIds.add(id);
    if (detailFailures > 0) {
      detailFailures--;
      throw const JmApiException('完整专栏请求失败');
    }
    final content = emptyDetail
        ? ''
        : longArticle
        ? List<String>.generate(
            80,
            (index) => '<p>完整正文第 ${index + 1} 段，风从窗边经过，长文继续向前。</p>',
          ).join()
        : '<p>列表预览第一段</p><img src="/static/article-a.jpg" alt="配图"><p>完整正文第二段&amp;补全。</p><img data-src="//cdn.example/article-b.png"><p>完整正文第三段。</p>';
    return _blog(id: id, title: '完整专栏标题', contentHtml: content);
  }

  @override
  Future<JmBlogPage> getBlogs({int page = 1}) async {
    requestedPages.add(page);
    if (page == 2 && pageTwoFailures > 0) {
      pageTwoFailures--;
      throw const JmApiException('专栏第二页失败');
    }
    final items = switch (page) {
      1 => List<JmBlog>.generate(
        6,
        (index) => _blog(
          id: 'blog-${index + 1}',
          title: '专栏文章 ${index + 1}',
          contentHtml: '<p>文章 ${index + 1} 摘要正文</p>',
        ),
      ),
      2 => [
        _blog(id: 'blog-7', title: '专栏文章 7', contentHtml: '<p>第二页文章</p>'),
        _blog(id: 'blog-8', title: '专栏文章 8', contentHtml: '<p>第二页文章</p>'),
      ],
      _ => const <JmBlog>[],
    };
    return JmBlogPage(items: items, total: 8, page: page);
  }
}

JmBlog _blog({
  required String id,
  required String title,
  required String contentHtml,
}) {
  return JmBlog(
    id: id,
    title: title,
    author: 'JM 编辑部',
    avatar: '',
    cover: 'https://img.example/cover-$id.jpg',
    category: '夜宵食堂',
    tags: const ['测试', '长文'],
    contentHtml: contentHtml,
    date: '2026-12-06',
    views: 651,
    comments: 2,
    likes: 3,
  );
}

Future<JmAppController> _controllerFor(
  JmApi api, {
  bool resetPreferences = true,
}) async {
  if (resetPreferences) SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  return JmAppController(preferences, api);
}

Future<void> _pumpArticle(
  WidgetTester tester, {
  required _BlogApi api,
  required JmBlog blog,
  required JmArticleReaderStore store,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool resumeSavedPosition = true,
  bool resetPreferences = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final controller = await _controllerFor(
    api,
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
        home: JmBlogDetailPage(
          key: ValueKey('article-${size.width}-${size.height}'),
          blog: blog,
          resumeSavedPosition: resumeSavedPosition,
          galleryPreloadImages: false,
          store: store,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 320));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('article parser preserves paragraph and image order', () {
    final blocks = JmArticleContentParser.parse(
      '<p>第一段</p><img data-src="//cdn.example/a.png" alt="配图"><p>第二段&amp;继续</p>',
      imageHost: 'https://img.example',
    );
    expect(blocks, hasLength(3));
    expect((blocks[0] as JmArticleTextBlock).text, '第一段');
    expect((blocks[1] as JmArticleImageBlock).url, 'https://cdn.example/a.png');
    expect((blocks[1] as JmArticleImageBlock).alt, '配图');
    expect((blocks[2] as JmArticleTextBlock).text, '第二段&继续');
  });

  test('article parser ignores data placeholders and resolves relatives', () {
    final blocks = JmArticleContentParser.parse(
      '<img src="data:image/gif;base64,AA==" data-original="/static/real.jpg">'
      '<img src="same.jpg"><img src="same.jpg">',
      imageHost: 'img.example',
    );
    expect(blocks.whereType<JmArticleImageBlock>(), hasLength(2));
    expect(
      blocks.whereType<JmArticleImageBlock>().first.url,
      'https://img.example/static/real.jpg',
    );
    expect(
      blocks.whereType<JmArticleImageBlock>().last.url,
      'https://img.example/same.jpg',
    );
  });

  test('article parser drops scripts and unsafe image schemes', () {
    final blocks = JmArticleContentParser.parse(
      '<style>.x{color:red}</style><script>alert(1)</script>'
      '<p>安全正文</p><img src="javascript:alert(1)">',
      imageHost: 'img.example',
    );
    expect(blocks, hasLength(1));
    expect((blocks.single as JmArticleTextBlock).text, '安全正文');
  });

  test('article progress and settings persist with clamped values', () async {
    const store = JmArticleReaderStore();
    await store.saveProgress(
      const JmArticleReaderProgress(
        blogId: 'blog-1',
        scrollFraction: 1.4,
        updatedAt: 9,
      ),
    );
    expect((await store.readProgress('blog-1'))?.scrollFraction, 1);

    await store.saveSettings(
      const JmArticleReaderSettings(
        fontSize: 80,
        lineHeight: 0.2,
        theme: JmArticleTheme.dark,
      ),
    );
    final settings = await store.readSettings();
    expect(settings?.fontSize, 26);
    expect(settings?.lineHeight, 1.5);
    expect(settings?.theme, JmArticleTheme.dark);
  });

  testWidgets('article fetches the full document and renders inline media', (
    tester,
  ) async {
    final api = _BlogApi();
    const store = JmArticleReaderStore();
    final initial = _blog(
      id: 'blog-1',
      title: '列表标题',
      contentHtml: '<p>列表预览第一段</p>',
    );
    await _pumpArticle(tester, api: api, blog: initial, store: store);
    await tester.pumpAndSettle();

    expect(api.requestedBlogIds, ['blog-1']);
    expect(find.text('完整专栏标题'), findsOneWidget);
    expect(find.textContaining('完整正文第二段&补全'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-article-image-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'article preview remains usable when full fetch fails and retries',
    (tester) async {
      final api = _BlogApi(detailFailures: 1);
      const store = JmArticleReaderStore();
      final initial = _blog(
        id: 'blog-preview',
        title: '预览标题',
        contentHtml: '<p>列表中的预览正文仍然可以阅读。</p>',
      );
      await _pumpArticle(tester, api: api, blog: initial, store: store);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('jm-article-load-banner')),
        findsOneWidget,
      );
      expect(find.textContaining('列表中的预览正文'), findsOneWidget);
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('jm-article-load-banner')),
        findsNothing,
      );
      expect(find.textContaining('完整正文第二段&补全'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('inline article image opens the immersive gallery', (
    tester,
  ) async {
    final api = _BlogApi();
    const store = JmArticleReaderStore();
    final initial = _blog(
      id: 'blog-gallery',
      title: '图文专栏',
      contentHtml: '<p>列表预览</p>',
    );
    await _pumpArticle(tester, api: api, blog: initial, store: store);
    await tester.pumpAndSettle();

    final image = find.byKey(const ValueKey('jm-article-image-1'));
    await tester.ensureVisible(image);
    await tester.tap(image);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.byKey(const ValueKey('jm-gallery-pages')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-gallery-back')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.byKey(const ValueKey('jm-article-scroll')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('article empty and failed states expose recovery actions', (
    tester,
  ) async {
    final api = _BlogApi(emptyDetail: true);
    const store = JmArticleReaderStore();
    final initial = _blog(id: 'blog-empty', title: '空专栏', contentHtml: '');
    await _pumpArticle(tester, api: api, blog: initial, store: store);
    await tester.pumpAndSettle();

    expect(find.text('这篇专栏暂时没有正文'), findsOneWidget);
    expect(find.text('重新加载'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('article settings update typography and theme', (tester) async {
    final api = _BlogApi();
    const store = JmArticleReaderStore();
    final initial = _blog(
      id: 'blog-settings',
      title: '设置测试',
      contentHtml: '<p>正文</p>',
    );
    await _pumpArticle(tester, api: api, blog: initial, store: store);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('jm-article-settings')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-article-settings-sheet')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('jm-article-theme-dark')));
    await tester.pump();
    await tester.drag(
      find.byKey(const ValueKey('jm-article-font-size')),
      const Offset(70, 0),
    );
    await tester.pump(const Duration(milliseconds: 80));
    final settings = await store.readSettings();
    expect(settings?.theme, JmArticleTheme.dark);
    expect(settings?.fontSize, greaterThan(16));
    await tester.tap(find.byKey(const ValueKey('jm-article-settings-close')));
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, const Color(0xFF111113));
    expect(tester.takeException(), isNull);
  });

  testWidgets('article restores and saves scroll progress', (tester) async {
    final api = _BlogApi(longArticle: true);
    const store = JmArticleReaderStore();
    await store.saveProgress(
      const JmArticleReaderProgress(
        blogId: 'blog-progress',
        scrollFraction: 0.5,
        updatedAt: 1,
      ),
    );
    final initial = _blog(id: 'blog-progress', title: '长文进度', contentHtml: '');
    await _pumpArticle(
      tester,
      api: api,
      blog: initial,
      store: store,
      resetPreferences: false,
    );
    await tester.pump(const Duration(milliseconds: 280));
    final indicator = tester.widget<LinearProgressIndicator>(
      find.byKey(const ValueKey('jm-article-reading-progress')),
    );
    expect(indicator.value, greaterThan(0.2));

    await tester.drag(
      find.byKey(const ValueKey('jm-article-scroll')),
      const Offset(0, 420),
    );
    await tester.pump(const Duration(milliseconds: 650));
    final progress = await store.readProgress('blog-progress');
    expect(progress?.scrollFraction, isNot(closeTo(0.5, 0.01)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('article back button preserves progress', (tester) async {
    final api = _BlogApi(longArticle: true);
    const store = JmArticleReaderStore();
    final controller = await _controllerFor(api);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final blog = _blog(id: 'blog-back', title: '返回进度', contentHtml: '');
    await tester.pumpWidget(
      ChangeNotifierProvider<JmAppController>.value(
        value: controller,
        child: MaterialApp(
          theme: buildJmTheme(Brightness.light),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  key: const ValueKey('open-article'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => JmBlogDetailPage(
                        blog: blog,
                        galleryPreloadImages: false,
                        store: store,
                      ),
                    ),
                  ),
                  child: const Text('打开专栏'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-article')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('jm-article-scroll')),
      const Offset(0, -480),
    );
    await tester.pump(const Duration(milliseconds: 650));
    await tester.tap(find.byKey(const ValueKey('jm-article-back')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('open-article')), findsOneWidget);
    final progress = await store.readProgress('blog-back');
    expect(progress?.scrollFraction, greaterThan(0.02));
    expect(tester.takeException(), isNull);
  });

  testWidgets('blog pagination pauses on failure and retries manually', (
    tester,
  ) async {
    final api = _BlogApi(pageTwoFailures: 1);
    final controller = await _controllerFor(api);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider<JmAppController>.value(
        value: controller,
        child: MaterialApp(
          theme: buildJmTheme(Brightness.light),
          home: const JmBlogsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -1400));
    await tester.pumpAndSettle();
    expect(api.requestedPages, [1, 2]);
    expect(
      find.byKey(const ValueKey('jm-blog-load-more-retry')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('jm-blog-load-more-retry')));
    await tester.pumpAndSettle();
    expect(api.requestedPages, [1, 2, 2]);
    await tester.scrollUntilVisible(
      find.text('专栏文章 8'),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('专栏文章 8'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('blog cards stack on compact large-text phones', (tester) async {
    final api = _BlogApi();
    final controller = await _controllerFor(api);
    const size = Size(320, 568);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider<JmAppController>.value(
        value: controller,
        child: MaterialApp(
          theme: buildJmTheme(Brightness.light),
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                size: size,
                textScaler: const TextScaler.linear(1.6),
              ),
              child: child!,
            );
          },
          home: const JmBlogsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('jm-blog-card-blog-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('article settings fit compact large-text phone', (tester) async {
    final api = _BlogApi();
    const store = JmArticleReaderStore();
    final initial = _blog(
      id: 'blog-compact',
      title: '紧凑屏专栏',
      contentHtml: '<p>正文</p>',
    );
    await _pumpArticle(
      tester,
      api: api,
      blog: initial,
      store: store,
      size: const Size(320, 568),
      textScale: 1.6,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-article-settings')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -240),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('jm-article-line-height')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  for (final config in const [
    (label: 'compact', size: Size(320, 568), scale: 1.6),
    (label: 'landscape', size: Size(844, 390), scale: 1.0),
    (label: 'desktop', size: Size(1440, 900), scale: 1.0),
  ]) {
    testWidgets('article remains usable at ${config.label} size', (
      tester,
    ) async {
      final api = _BlogApi(longArticle: true);
      const store = JmArticleReaderStore();
      final initial = _blog(
        id: 'blog-size-${config.label}',
        title: '多端专栏',
        contentHtml: '<p>预览正文</p>',
      );
      await _pumpArticle(
        tester,
        api: api,
        blog: initial,
        store: store,
        size: config.size,
        textScale: config.scale,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('jm-article-scroll')), findsOneWidget);
      expect(find.byKey(const ValueKey('jm-article-back')), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('jm-article-scroll')),
        const Offset(0, -220),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
