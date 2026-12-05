import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/auth/jm_preferences_controller.dart';
import 'package:jmora/jm/models/jm_extended_models.dart';
import 'package:jmora/jm/models/jm_models.dart';
import 'package:jmora/jm/models/jm_movie_models.dart';
import 'package:jmora/jm/pages/category_page.dart';
import 'package:jmora/jm/pages/detail_page.dart';
import 'package:jmora/jm/pages/games_page.dart';
import 'package:jmora/jm/pages/home_page.dart';
import 'package:jmora/jm/pages/movies_page.dart';
import 'package:jmora/jm/pages/search_page.dart';
import 'package:jmora/jm/theme/jm_theme.dart';

const _comic = JmComicSummary(
  id: '350234',
  name: '周日傍晚的约定',
  author: '测试作者',
  description: '测试简介',
  coverUrl: '',
  category: '恋爱',
  subCategory: '校园',
  updateAt: 1764892800,
  addDate: '2026-12-01',
  isFavorite: false,
  liked: false,
);

class _FakeJmApi extends JmApi {
  final List<String> requestedDetailTypes = [];

  @override
  Future<JmComicDetail> getAlbum(String id) async => const JmComicDetail(
    id: '350234',
    name: '周日傍晚的约定',
    description: '测试简介',
    coverUrl: '',
    authors: ['测试作者'],
    tags: ['校园', '恋爱'],
    works: [],
    actors: [],
    series: [],
    related: [],
    seriesId: '',
    totalPhotos: 20,
    totalViews: 1200,
    likes: 320,
    commentCount: 8,
    addTime: 1764892800,
    isFavorite: false,
    liked: false,
    price: '',
    purchased: '',
  );

  @override
  Future<List<JmPromoteSection>> getPromote() async => const [
    JmPromoteSection(
      id: 'weekly',
      title: '本周精选',
      type: 'weekly',
      filterValue: '',
      items: [_comic],
    ),
  ];

  @override
  Future<JmPagedComics> getLatest(int page) async =>
      const JmPagedComics(items: [_comic], total: 1, page: 1);

  @override
  Future<int> getUnreadNotificationCount() async => 2;

  @override
  Future<JmCategoryCatalog> getCategories() async => const JmCategoryCatalog(
    categories: [
      JmCategory(
        id: '1',
        name: '同人',
        slug: 'doujin',
        type: 'category',
        subCategories: [
          JmSubCategory(id: '2', name: '校园', slug: 'school'),
          JmSubCategory(id: '3', name: '恋爱', slug: 'romance'),
        ],
      ),
      JmCategory(
        id: '4',
        name: '单本',
        slug: 'single',
        type: 'category',
        subCategories: [],
      ),
    ],
    blocks: [
      JmCategoryBlock(title: '热门标签', tags: ['校园', '恋爱', '剧情']),
    ],
  );

  @override
  Future<JmMoviePage> getMovies(
    int page, {
    String videoType = 'movie',
    String searchQuery = '',
    String subCategory = '',
  }) async => const JmMoviePage(
    items: [
      JmMovieSummary(
        id: '100',
        title: '雨夜电影',
        photo: '',
        date: '2026-12-01',
        views: 1200,
        videoType: 'movie',
        duration: '02:15',
        description: '测试影片',
      ),
    ],
    total: 1,
    page: 1,
  );

  @override
  Future<JmMovieDetail> getMovie(
    String id, {
    String videoType = 'movie',
  }) async {
    requestedDetailTypes.add(videoType);
    return JmMovieDetail(
      video: JmMovieSummary(
        id: id,
        title: '雨夜电影',
        photo: '',
        date: '2026-12-01',
        views: 1200,
        videoType: videoType,
        duration: '02:15',
        description: '测试影片',
      ),
      videoSrc: 'http://cdn.example.com/$id/index.m3u8',
      fullUrl: '',
      factory: '',
      characters: '',
      girls: const [],
      tags: const [],
      description: '测试影片',
      relatedVideos: const [],
      videoSeries: const [],
      originalManga: const [],
    );
  }

  @override
  Future<List<String>> getHotTags() async => const ['校园', '恋爱', '剧情'];
}

class _PagedGamesApi extends _FakeJmApi {
  _PagedGamesApi({this.failPageTwo = false});

  bool failPageTwo;
  final List<int> requestedPages = [];

  JmGame gameFor(int index) {
    return JmGame(
      id: 'game-$index',
      title: '测试游戏$index',
      description: '游戏简介$index',
      cover: '',
      link: '',
      linkTitle: '立即游玩',
      platforms: const ['Android'],
      category: '动作',
      categoryType: '手游',
      clicks: index * 10,
      updateAt: 0,
    );
  }

  @override
  Future<JmGameCatalog> getGames({
    int page = 1,
    String category = '',
    String gameType = '',
    String query = '',
  }) async {
    requestedPages.add(page);
    if (page == 2 && failPageTwo) {
      throw const JmApiException('游戏第二页读取失败');
    }
    final items = switch (page) {
      1 => List<JmGame>.generate(6, (index) => gameFor(index + 1)),
      2 => [gameFor(5), gameFor(7), gameFor(8)],
      _ => const <JmGame>[],
    };
    return JmGameCatalog(
      items: items,
      hot: page == 1 ? [gameFor(1)] : const [],
      categories: page == 1
          ? const [JmGameCategory(name: '动作', slug: 'action')]
          : const [],
      total: 8,
      page: page,
    );
  }
}

Future<Widget> _app(Widget page, {JmApi? apiOverride}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final api = apiOverride ?? _FakeJmApi();
  final app = JmAppController(prefs, api);
  final preferences = JmPreferencesController(prefs);
  return MultiProvider(
    providers: [
      Provider<JmApi>.value(value: api),
      ChangeNotifierProvider<JmAppController>.value(value: app),
      ChangeNotifierProvider<JmPreferencesController>.value(value: preferences),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildJmTheme(Brightness.light),
      home: page,
    ),
  );
}

void main() {
  testWidgets('category page renders responsive catalog layout', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _app(const JmCategoryPage()));
    await tester.pumpAndSettle();

    expect(find.text('浏览分类'), findsOneWidget);
    expect(find.text('同人'), findsOneWidget);
    expect(find.text('热门标签'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('movies page renders segmented filters and media grid', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _app(const JmMoviesPage()));
    await tester.pumpAndSettle();

    expect(find.text('影片'), findsOneWidget);
    expect(find.text('电影'), findsOneWidget);
    expect(find.text('雨夜电影'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('video and cos tabs keep their selected type in detail', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _FakeJmApi();
    await tester.pumpWidget(await _app(const JmMoviesPage(), apiOverride: api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('视频'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('雨夜电影'));
    await tester.pumpAndSettle();
    expect(find.text('播放影片'), findsOneWidget);
    expect(api.requestedDetailTypes, ['video']);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('写真'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('雨夜电影'));
    await tester.pumpAndSettle();
    expect(api.requestedDetailTypes, ['video', 'cos']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('games page paginates without duplicates and resets filters', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedGamesApi();
    await tester.pumpWidget(await _app(const JmGamesPage(), apiOverride: api));
    await tester.pumpAndSettle();

    expect(find.text('测试游戏1'), findsNWidgets(2));
    expect(find.text('测试游戏8'), findsNothing);
    await tester.drag(
      find.byKey(const ValueKey('jm-games-scroll')),
      const Offset(0, -2400),
    );
    await tester.pumpAndSettle();

    expect(api.requestedPages, [1, 2]);
    expect(find.text('测试游戏5'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('jm-games-scroll')),
      const Offset(0, -1600),
    );
    await tester.pumpAndSettle();
    expect(find.text('已经到底了'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('jm-games-scroll')),
      const Offset(0, 4000),
    );
    await tester.pumpAndSettle();
    final requestsBeforeCategory = api.requestedPages.length;
    await tester.tap(find.byKey(const ValueKey('jm-game-category-action')));
    await tester.pumpAndSettle();
    expect(api.requestedPages.sublist(requestsBeforeCategory), [1]);
    expect(find.text('测试游戏1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('games load-more failure pauses and retries manually', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedGamesApi(failPageTwo: true);
    await tester.pumpWidget(await _app(const JmGamesPage(), apiOverride: api));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const ValueKey('jm-games-scroll')),
      const Offset(0, -2400),
    );
    await tester.pumpAndSettle();
    expect(find.text('加载失败，点此重试'), findsOneWidget);
    expect(api.requestedPages, [1, 2]);

    api.failPageTwo = false;
    await tester.tap(find.text('加载失败，点此重试'));
    await tester.pumpAndSettle();
    expect(api.requestedPages, [1, 2, 2]);
    expect(find.text('测试游戏5'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('jm-games-scroll')),
      const Offset(0, -1600),
    );
    await tester.pumpAndSettle();
    expect(find.text('已经到底了'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search discovery uses grouped panels', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _app(const JmSearchPage(standalone: true)));
    await tester.pumpAndSettle();

    expect(find.text('不知道看什么？'), findsOneWidget);
    expect(find.text('热门标签'), findsOneWidget);
    expect(find.text('校园'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home feed renders hero, shortcuts and latest grid', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _app(const JmHomePage()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('JMora'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('jm-home-shortcut-weekly')),
      findsOneWidget,
    );
    expect(find.text('最近上新'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail more menu exposes real secondary actions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _app(const JmDetailPage(id: '350234')));
    await tester.pumpAndSettle();

    expect(find.text('周日傍晚的约定'), findsWidgets);
    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();

    expect(find.text('复制漫画链接'), findsOneWidget);
    expect(find.text('在浏览器打开'), findsOneWidget);
    expect(find.text('查看官方下载'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
