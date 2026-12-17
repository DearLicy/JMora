import 'dart:async';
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
import 'package:jmora/jm/models/jm_movie_models.dart';
import 'package:jmora/jm/pages/category_page.dart';
import 'package:jmora/jm/pages/detail_page.dart';
import 'package:jmora/jm/pages/games_page.dart';
import 'package:jmora/jm/pages/home_page.dart';
import 'package:jmora/jm/pages/movies_page.dart';
import 'package:jmora/jm/pages/movie_detail_page.dart';
import 'package:jmora/jm/pages/novel_pages.dart';
import 'package:jmora/jm/pages/search_page.dart';
import 'package:jmora/jm/pages/video_player_page.dart';
import 'package:jmora/jm/services/jm_video_history_store.dart';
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

class _MovieSeriesApi extends _FakeJmApi {
  final List<String> requestedIds = [];

  @override
  Future<JmMovieDetail> getMovie(
    String id, {
    String videoType = 'movie',
  }) async {
    requestedIds.add(id);
    final series = [
      _seriesSummary('200', '主线影片', videoType),
      _seriesSummary('201', '续作 A', videoType),
      _seriesSummary('202', '续作 B', videoType),
    ];
    final current = series.firstWhere((item) => item.id == id);
    return JmMovieDetail(
      video: current,
      videoSrc: 'http://cdn.example.com/$id/index.m3u8',
      fullUrl: '',
      factory: '',
      characters: '',
      girls: const [],
      tags: const [],
      description: '系列影片详情',
      relatedVideos: const [],
      videoSeries: series,
      originalManga: const [],
    );
  }

  JmMovieSummary _seriesSummary(String id, String title, String videoType) {
    return JmMovieSummary(
      id: id,
      title: title,
      photo: '',
      date: '2026-12-06',
      views: 100,
      videoType: videoType,
      duration: '02:00',
      description: '系列影片',
    );
  }
}

class _FailingMoviesApi extends _FakeJmApi {
  @override
  Future<JmMoviePage> getMovies(
    int page, {
    String videoType = 'movie',
    String searchQuery = '',
    String subCategory = '',
  }) async {
    throw const JmApiException('影片列表暂时不可用');
  }
}

class _FavoriteFolderDetailApi extends _FakeJmApi {
  final edits = <Map<String, String>>[];

  @override
  Future<JmComicDetail> getAlbum(String id) async {
    final detail = await super.getAlbum(id);
    return JmComicDetail(
      id: detail.id,
      name: detail.name,
      description: detail.description,
      coverUrl: detail.coverUrl,
      authors: detail.authors,
      tags: detail.tags,
      works: detail.works,
      actors: detail.actors,
      series: detail.series,
      related: detail.related,
      seriesId: detail.seriesId,
      totalPhotos: detail.totalPhotos,
      totalViews: detail.totalViews,
      likes: detail.likes,
      commentCount: detail.commentCount,
      addTime: detail.addTime,
      isFavorite: true,
      liked: detail.liked,
      price: detail.price,
      purchased: detail.purchased,
    );
  }

  @override
  Future<List<JmFavoriteFolder>> getFavoriteFolders() async => const [
    JmFavoriteFolder(id: 'folder-1', name: '剧情收藏', count: 3),
  ];

  @override
  Future<JmFavoriteResult> editFavoriteFolder({
    required String type,
    required String folderName,
    String folderId = '',
    String albumId = '',
  }) async {
    edits.add({
      'type': type,
      'folder_name': folderName,
      'folder_id': folderId,
      'aid': albumId,
    });
    return const JmFavoriteResult(
      status: 'ok',
      type: JmFavoriteType.move,
      message: '已移动',
    );
  }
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

JmNovelSummary _novelSummary(
  String id,
  String title, {
  String author = '小说作者',
  String lastChapter = '第一章',
}) {
  return JmNovelSummary(
    id: id,
    title: title,
    author: author,
    cover: '',
    description: '小说简介',
    tags: const ['校园'],
    likes: 12,
    views: 120,
    lastChapterTitle: lastChapter,
    updateAt: 0,
  );
}

class _PagedNovelApi extends _FakeJmApi {
  _PagedNovelApi({
    this.failFavoritePageTwo = false,
    this.failInitialFavorites = false,
    this.emptyAllFavorites = false,
    this.failCommentPageTwo = false,
    this.failFolderMutation = false,
  });

  bool failFavoritePageTwo;
  bool failInitialFavorites;
  bool emptyAllFavorites;
  bool failCommentPageTwo;
  bool failFolderMutation;
  final List<int> requestedFavoritePages = [];
  final List<String> requestedFolderIds = [];
  final List<String> requestedNovelFavoriteIds = [];
  final List<String> requestedLikeIds = [];
  final List<int> requestedForumPages = [];
  final List<String> requestedForumNovelIds = [];
  final List<String> postedComments = [];
  final List<String> postedReplyTargets = [];
  final List<String> deletedCommentIds = [];
  final List<
    ({int page, String filter, String query, String order, String time})
  >
  requestedNovelPages = [];
  final List<({String type, String folderId, String folderName})>
  requestedFolderEdits = [];
  final List<JmFavoriteFolder> _folders = [
    const JmFavoriteFolder(id: 'folder-1', name: '剧情小说', count: 8),
    const JmFavoriteFolder(id: 'folder-2', name: '短篇小说', count: 0),
  ];
  int _nextFolderId = 3;
  int _favoriteToggleCount = 0;

  @override
  Future<JmNovelPage> getNovels({
    int page = 1,
    String filter = '',
    String query = '',
    String order = '',
    String time = '',
  }) async {
    requestedNovelPages.add((
      page: page,
      filter: filter,
      query: query,
      order: order,
      time: time,
    ));
    if (time.isNotEmpty) {
      return const JmNovelPage(items: [], total: 0, page: 1);
    }
    return JmNovelPage(
      items: [_novelSummary('discover-1', '发现小说')],
      total: 1,
      page: page,
    );
  }

  @override
  Future<JmNovelFavoritesPage> getNovelFavorites({
    int page = 1,
    String folderId = '0',
  }) async {
    requestedFavoritePages.add(page);
    requestedFolderIds.add(folderId);
    if (page == 1 && failInitialFavorites) {
      throw const JmApiException('小说收藏读取失败');
    }
    if (emptyAllFavorites) {
      return JmNovelFavoritesPage(
        items: [],
        folders: _folders,
        total: 0,
        page: 1,
      );
    }
    if (folderId == 'folder-2') {
      return JmNovelFavoritesPage(
        items: [],
        folders: _folders,
        total: 0,
        page: 1,
      );
    }
    if (folderId != '0') {
      return JmNovelFavoritesPage(
        items: [_novelSummary('folder-1-novel', '收藏夹小说')],
        folders: _folders,
        total: 1,
        page: page,
      );
    }
    if (page == 2 && failFavoritePageTwo) {
      throw const JmApiException('小说收藏第二页读取失败');
    }
    final items = switch (page) {
      1 => List<JmNovelSummary>.generate(
        6,
        (index) => _novelSummary('novel-${index + 1}', '收藏小说${index + 1}'),
      ),
      2 => [
        _novelSummary('novel-5', '收藏小说5'),
        _novelSummary('novel-7', '收藏小说7'),
        _novelSummary('novel-8', '收藏小说8'),
      ],
      _ => const <JmNovelSummary>[],
    };
    return JmNovelFavoritesPage(
      items: items,
      folders: _folders,
      total: 8,
      page: page,
    );
  }

  @override
  Future<JmNovelDetail> getNovel(String id) async {
    return JmNovelDetail(
      id: id,
      title: '收藏小说1',
      author: '小说作者',
      cover: '',
      description: '小说简介',
      tags: const ['校园'],
      chapters: const [
        JmNovelChapter(
          id: 'chapter-1',
          title: '第一章',
          sort: 0,
          purchased: true,
          needBuy: false,
          needLogin: false,
          isNew: false,
        ),
      ],
      related: const [],
      views: 120,
      likes: 12,
      commentCount: 3,
      isFavorite: _favoriteToggleCount.isOdd,
      liked: false,
      status: 'Ongoing',
      updateAt: 0,
    );
  }

  @override
  Future<JmFavoriteResult> toggleNovelFavorite(String id) async {
    requestedNovelFavoriteIds.add(id);
    _favoriteToggleCount++;
    final favorite = _favoriteToggleCount.isOdd;
    return JmFavoriteResult(
      status: 'ok',
      type: favorite ? JmFavoriteType.add : JmFavoriteType.remove,
      message: favorite ? '已加入收藏' : '已取消收藏',
    );
  }

  @override
  Future<bool> toggleLike(String id) async {
    requestedLikeIds.add(id);
    return true;
  }

  @override
  Future<JmForumPage> getForum({
    int page = 1,
    String mode = '',
    String comicId = '',
    String novelId = '',
  }) async {
    requestedForumPages.add(page);
    requestedForumNovelIds.add(novelId);
    if (page == 2 && failCommentPageTwo) {
      throw const JmApiException('评论第二页读取失败');
    }
    if (page == 1 && deletedCommentIds.contains('comment-1')) {
      return const JmForumPage(items: [], total: 1, page: 1);
    }
    final items = switch (page) {
      1 => [
        JmForumPost(
          id: 'comment-1',
          author: '读者一',
          avatar: '',
          contentHtml: '<p>第一条小说评论</p>',
          date: '刚刚',
          likes: 1,
          levelName: 'Lv.1',
          spoiler: false,
          uid: 'novel-user',
          replies: const [
            JmForumReply(
              id: 'reply-1',
              author: '回复者',
              avatar: '',
              contentHtml: '<p>第一条回复</p>',
              date: '刚刚',
              level: 2,
              levelName: 'Lv.2',
              uid: 'novel-user',
            ),
          ],
        ),
      ],
      2 => [
        JmForumPost(
          id: 'comment-2',
          author: '读者二',
          avatar: '',
          contentHtml: '<p>第二条小说评论</p>',
          date: '刚刚',
          likes: 2,
          levelName: 'Lv.2',
          spoiler: false,
        ),
      ],
      _ => const <JmForumPost>[],
    };
    return JmForumPage(items: items, total: 2, page: page);
  }

  @override
  Future<String> postComment({
    required String content,
    String albumId = '',
    String novelId = '',
    String replyTo = '',
  }) async {
    postedComments.add(content);
    postedReplyTargets.add(replyTo);
    return '评论已发送';
  }

  @override
  Future<JmFavoriteResult> deleteComment({
    required String commentId,
    String albumId = '',
    String novelId = '',
    String bookId = '',
  }) async {
    deletedCommentIds.add(commentId);
    return const JmFavoriteResult(
      status: 'ok',
      type: JmFavoriteType.remove,
      message: '评论已删除',
    );
  }

  @override
  Future<JmFavoriteResult> editNovelFavoriteFolder({
    required String type,
    required String folderName,
    String folderId = '',
    String novelId = '',
  }) async {
    requestedFolderEdits.add((
      type: type,
      folderId: folderId,
      folderName: folderName,
    ));
    if (failFolderMutation) {
      throw const JmApiException('收藏夹操作失败');
    }
    if (type == 'add') {
      final id = 'folder-${_nextFolderId++}';
      _folders.add(JmFavoriteFolder(id: id, name: folderName, count: 0));
    } else if (type == 'edit') {
      final index = _folders.indexWhere((folder) => folder.id == folderId);
      if (index >= 0) {
        _folders[index] = JmFavoriteFolder(
          id: folderId,
          name: folderName,
          count: _folders[index].count,
        );
      }
    } else if (type == 'del') {
      _folders.removeWhere((folder) => folder.id == folderId);
    }
    return JmFavoriteResult(
      status: 'ok',
      type: JmFavoriteType.unknown,
      message: type == 'add'
          ? '收藏夹已创建'
          : type == 'edit'
          ? '收藏夹已重命名'
          : '收藏夹已删除',
    );
  }
}

const _novelTestUser = JmUser(
  uid: 'novel-user',
  username: '小说收藏用户',
  email: '',
  photo: '',
  coin: 100,
  level: 2,
  levelName: 'Lv.2',
  exp: 10,
  nextLevelExp: 100,
  expPercent: 10,
  favorites: 8,
  favoriteLimit: 100,
  adFree: false,
  badges: [],
  session: 'session-test',
  token: 'token-test',
);

Map<String, Object> get _novelLoggedInPreferences => {
  'jm_user': jsonEncode(_novelTestUser.toJson()),
  'jm_token': _novelTestUser.token,
};

class _DelayedSearchApi extends _FakeJmApi {
  final requests = <String, Completer<JmSearchResult>>{};

  @override
  Future<JmSearchResult> search(
    String query,
    int page, {
    String order = 'mr',
    String time = 'a',
  }) => requests.putIfAbsent(query, Completer<JmSearchResult>.new).future;
}

class _DelayedCategoryApi extends _FakeJmApi {
  final requests = <String, Completer<JmSearchResult>>{};

  @override
  Future<JmSearchResult> filterCategory({
    required int page,
    required String category,
    String order = 'mv',
    String time = 'a',
  }) => requests.putIfAbsent(order, Completer<JmSearchResult>.new).future;
}

class _DuplicateCategoryApi extends _FakeJmApi {
  @override
  Future<JmSearchResult> filterCategory({
    required int page,
    required String category,
    String order = 'mv',
    String time = 'a',
  }) async => JmSearchResult(
    items: page == 1 ? const [_comic, _comic] : const [],
    total: 1,
    page: page,
    query: '',
  );
}

class _PagedCategoryApi extends _FakeJmApi {
  final requests = <String, List<int>>{};

  @override
  Future<JmSearchResult> filterCategory({
    required int page,
    required String category,
    String order = 'mv',
    String time = 'a',
  }) async {
    (requests[order] ??= []).add(page);
    JmComicSummary comic(int id) =>
        JmComicSummary.fromJson({'id': '$id', 'name': '作品 $id'});
    return JmSearchResult(
      items: switch (page) {
        1 => List.generate(16, comic),
        2 => [comic(15)], // A non-empty, overlapping page is not the end.
        3 => [comic(16)],
        _ => [],
      },
      total: 0, // Some providers omit the total.
      page: page,
      query: '',
    );
  }
}

class _PagedSearchLatestApi extends _FakeJmApi {
  final requestedPages = <int>[];

  @override
  Future<JmPagedComics> getLatest(int page) async {
    requestedPages.add(page);
    final items = switch (page) {
      1 => [_comic],
      2 => [
        JmComicSummary.fromJson({'id': '2', 'name': '下一页作品'}),
      ],
      _ => <JmComicSummary>[],
    };
    // /latest reports the size of this page, not a catalog-wide total.
    return JmPagedComics(items: items, total: items.length, page: page);
  }
}

Future<Widget> _app(
  Widget page, {
  JmApi? apiOverride,
  Map<String, Object> initialValues = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialValues);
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

  testWidgets('category lists a duplicate provider item only once', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      await _app(const JmCategoryPage(), apiOverride: _DuplicateCategoryApi()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('同人'));
    await tester.pumpAndSettle();
    expect(find.text('1 部作品'), findsOneWidget);
    expect(find.text(_comic.name), findsOneWidget);
  });

  testWidgets('category stops scrolling requests at an empty page per sort', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedCategoryApi();
    await tester.pumpWidget(
      await _app(const JmCategoryPage(), apiOverride: api),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('同人'));
    await tester.pumpAndSettle();

    Future<void> scrollPastEnd() async {
      final grid = find.byType(GridView);
      for (var i = 0; i < 8; i++) {
        // Move through the real results grid repeatedly, including at its end.
        await tester.drag(grid, const Offset(0, -500));
        await tester.pumpAndSettle();
      }
    }

    await scrollPastEnd();
    expect(find.text('17 部作品'), findsOneWidget);
    expect(api.requests['mv'], [1, 2, 3, 4]);

    await tester.tap(find.text('最近更新'));
    await tester.pumpAndSettle();
    await scrollPastEnd();
    expect(find.text('17 部作品'), findsOneWidget);
    expect(api.requests['mr'], [1, 2, 3, 4]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('category keeps newer sort after a delayed response', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _DelayedCategoryApi();
    await tester.pumpWidget(
      await _app(const JmCategoryPage(), apiOverride: api),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('同人'));
    await tester.pump();
    await tester.tap(find.text('最近更新'));
    await tester.pump();

    api.requests['mr']!.complete(
      const JmSearchResult(items: [_comic], total: 1, page: 1, query: ''),
    );
    await tester.pumpAndSettle();
    expect(find.text(_comic.name), findsOneWidget);

    api.requests['mv']!.complete(
      const JmSearchResult(items: [], total: 0, page: 1, query: ''),
    );
    await tester.pumpAndSettle();
    expect(find.text(_comic.name), findsOneWidget);
    expect(find.text('这个分类还没有内容'), findsNothing);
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

  testWidgets('movies page resumes recent viewing and can remove an entry', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entry = JmVideoHistoryEntry(
      contentId: 'history-video',
      title: '继续观看测试',
      poster: '',
      videoType: 'video',
      position: const Duration(seconds: 40),
      duration: const Duration(minutes: 2),
      updatedAt: 1,
    );
    await tester.pumpWidget(
      await _app(
        const JmMoviesPage(),
        initialValues: {
          JmVideoHistoryStore.storageKey: jsonEncode([entry.toJson()]),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('jm-movie-history-section')),
      findsOneWidget,
    );
    expect(find.text('继续观看'), findsOneWidget);
    expect(find.text('继续观看测试'), findsOneWidget);
    expect(find.textContaining('已看 33%'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.byKey(const ValueKey('jm-movie-history-remove-history-video')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-movie-history-section')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('recent video history remains usable when the list is offline', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entry = JmVideoHistoryEntry(
      contentId: 'offline-video',
      title: '离线继续观看',
      poster: '',
      videoType: 'movie',
      position: const Duration(seconds: 40),
      duration: const Duration(minutes: 2),
      updatedAt: 1,
    );
    await tester.pumpWidget(
      await _app(
        const JmMoviesPage(),
        apiOverride: _FailingMoviesApi(),
        initialValues: {
          JmVideoHistoryStore.storageKey: jsonEncode([entry.toJson()]),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('jm-movie-history-section')),
      findsOneWidget,
    );
    expect(find.text('离线继续观看'), findsOneWidget);
    expect(find.textContaining('影片列表暂时不可用'), findsOneWidget);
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

  testWidgets('movie detail exposes series and replaces with selected entry', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _MovieSeriesApi();
    await tester.pumpWidget(
      await _app(
        const JmMovieDetailPage(id: '200', videoType: 'movie'),
        apiOverride: api,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('jm-movie-series')), findsOneWidget);
    expect(find.text('影片系列'), findsOneWidget);
    expect(find.text('主线影片'), findsWidgets);
    expect(find.text('续作 A'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('续作 A'),
      find.byType(CustomScrollView),
      const Offset(0, -260),
    );
    await tester.tap(find.text('续作 A'));
    await tester.pumpAndSettle();
    expect(api.requestedIds, ['200', '201']);
    expect(find.text('续作 A'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('movie player receives the next series title and can auto-play', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _MovieSeriesApi();
    final playedTitles = <String>[];
    await tester.pumpWidget(
      await _app(
        JmMovieDetailPage(
          id: '200',
          videoType: 'movie',
          playerBuilder: (context, player) {
            playedTitles.add(player.nextEpisodeTitle);
            return Scaffold(
              body: Center(
                child: FilledButton(
                  key: const ValueKey('finish-next-episode'),
                  onPressed: () {
                    Navigator.pop(context, JmVideoPlayerDecision.nextEpisode);
                  },
                  child: Text(player.nextEpisodeTitle),
                ),
              ),
            );
          },
        ),
        apiOverride: api,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('播放影片'));
    await tester.pumpAndSettle();
    expect(playedTitles, ['续作 A']);
    expect(find.text('续作 A'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('finish-next-episode')));
    await tester.pumpAndSettle();
    expect(api.requestedIds, ['200', '201']);
    expect(playedTitles, ['续作 A', '续作 B']);
    expect(find.text('续作 B'), findsOneWidget);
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

  testWidgets('novel favorites require login without changing discovery', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(await _app(const JmNovelsPage(), apiOverride: api));
    await tester.pumpAndSettle();

    expect(find.text('发现小说'), findsOneWidget);
    await tester.tap(find.text('小说收藏'));
    await tester.pumpAndSettle();

    expect(find.text('登录后查看小说收藏'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-novel-login')), findsOneWidget);
    expect(api.requestedFavoritePages, isEmpty);
    await tester.tap(find.byKey(const ValueKey('jm-novel-login')));
    await tester.pumpAndSettle();
    expect(find.text('登录禁漫账号'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel discovery applies sort and time filters', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(await _app(const JmNovelsPage(), apiOverride: api));
    await tester.pumpAndSettle();

    expect(api.requestedNovelPages.last.order, 'mr');
    expect(api.requestedNovelPages.last.time, '');

    await tester.tap(find.byKey(const ValueKey('jm-novel-sort-today')));
    await tester.pumpAndSettle();
    expect(api.requestedNovelPages.last.page, 1);
    expect(api.requestedNovelPages.last.order, '');
    expect(api.requestedNovelPages.last.time, 't');
    expect(find.text('当前筛选没有小说'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('jm-novel-sort-strip')),
      const Offset(-320, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-novel-sort-views')));
    await tester.pumpAndSettle();
    expect(api.requestedNovelPages.last.page, 1);
    expect(api.requestedNovelPages.last.order, 'mv');
    expect(api.requestedNovelPages.last.time, '');
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel favorites paginate, dedupe and switch folders', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        const JmNovelsPage(),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('小说收藏'));
    await tester.pumpAndSettle();
    expect(find.text('剧情小说'), findsOneWidget);
    expect(find.text('短篇小说'), findsOneWidget);
    expect(api.requestedFavoritePages, [1]);

    await tester.drag(
      find.byKey(const ValueKey('jm-novel-favorites-scroll')),
      const Offset(0, -2200),
    );
    await tester.pumpAndSettle();
    expect(api.requestedFavoritePages, [1, 2]);
    expect(find.text('收藏小说5'), findsOneWidget);
    expect(find.text('收藏小说8'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('jm-novel-favorites-scroll')),
      const Offset(0, 3000),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-novel-folder-folder-1')));
    await tester.pumpAndSettle();
    expect(api.requestedFolderIds.last, 'folder-1');
    expect(find.text('收藏夹小说'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel favorites load-more failure retries the same page', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi(failFavoritePageTwo: true);
    await tester.pumpWidget(
      await _app(
        const JmNovelsPage(),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('小说收藏'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('jm-novel-favorites-scroll')),
      const Offset(0, -2200),
    );
    await tester.pumpAndSettle();
    expect(find.text('加载失败，点此重试'), findsOneWidget);
    expect(api.requestedFavoritePages, [1, 2]);

    api.failFavoritePageTwo = false;
    await tester.tap(find.text('加载失败，点此重试'));
    await tester.pumpAndSettle();
    expect(api.requestedFavoritePages, [1, 2, 2]);
    expect(find.text('收藏小说7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel favorites adapt to desktop width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        const JmNovelsPage(),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('小说收藏'));
    await tester.pumpAndSettle();
    expect(find.text('我的小说收藏'), findsOneWidget);
    expect(find.text('剧情小说'), findsOneWidget);
    expect(find.text('短篇小说'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel favorites show empty and recoverable error states', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final emptyApi = _PagedNovelApi(emptyAllFavorites: true);
    await tester.pumpWidget(
      await _app(
        const JmNovelsPage(key: ValueKey('novel-empty-test')),
        apiOverride: emptyApi,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('小说收藏'));
    await tester.pumpAndSettle();
    expect(find.text('还没有收藏小说'), findsOneWidget);

    final errorApi = _PagedNovelApi(failInitialFavorites: true);
    await tester.pumpWidget(
      await _app(
        const JmNovelsPage(key: ValueKey('novel-error-test')),
        apiOverride: errorApi,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('小说收藏'));
    await tester.pumpAndSettle();
    expect(find.text('小说收藏读取失败'), findsOneWidget);

    errorApi.failInitialFavorites = false;
    await tester.tap(find.text('重新加载'));
    await tester.pumpAndSettle();
    expect(find.text('收藏小说1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel folder manager creates, renames and deletes folders', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        const JmNovelsPage(),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('小说收藏'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('管理'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-novel-folder-manager')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('jm-novel-folder-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-folder-name-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('请输入收藏夹名称'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('jm-folder-name-input')),
      '新收藏夹',
    );
    await tester.tap(find.byKey(const ValueKey('jm-folder-name-confirm')));
    await tester.pumpAndSettle();
    expect(api.requestedFolderEdits.last.type, 'add');
    expect(
      find.byKey(const ValueKey('jm-novel-folder-row-folder-3')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('jm-novel-folder-rename-folder-1')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('jm-folder-name-input')),
      '剧情精选',
    );
    await tester.tap(find.byKey(const ValueKey('jm-folder-name-confirm')));
    await tester.pumpAndSettle();
    expect(api.requestedFolderEdits.last.type, 'edit');
    expect(api.requestedFolderEdits.last.folderId, 'folder-1');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('jm-novel-folder-row-folder-1')),
        matching: find.text('剧情精选'),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('jm-novel-folder-delete-folder-3')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-folder-delete-confirm')));
    await tester.pumpAndSettle();
    expect(api.requestedFolderEdits.last.type, 'del');
    expect(
      find.byKey(const ValueKey('jm-novel-folder-row-folder-3')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel folder mutation failure keeps the manager usable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi(failFolderMutation: true);
    await tester.pumpWidget(
      await _app(
        const JmNovelsPage(),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('小说收藏'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('管理'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-novel-folder-add')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('jm-folder-name-input')),
      '失败收藏夹',
    );
    await tester.tap(find.byKey(const ValueKey('jm-folder-name-confirm')));
    await tester.pumpAndSettle();

    expect(api.requestedFolderEdits.single.type, 'add');
    expect(find.text('收藏夹操作失败'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('jm-novel-folder-manager')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel folder manager adapts to desktop width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        const JmNovelsPage(),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('小说收藏'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('管理'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('jm-novel-folder-manager')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('jm-novel-folder-add')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel detail toggles favorite for a logged-in user', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        JmNovelDetailPage(novel: _novelSummary('novel-1', '收藏小说1')),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('收藏'), findsOneWidget);
    expect(find.text('点赞 12'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-novel-like')));
    await tester.pumpAndSettle();
    expect(api.requestedLikeIds, ['novel-1']);
    expect(find.text('点赞 13'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-novel-like')));
    await tester.pumpAndSettle();
    expect(api.requestedLikeIds, ['novel-1', 'novel-1']);
    expect(find.text('点赞 12'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('jm-novel-favorite')));
    await tester.pumpAndSettle();

    expect(api.requestedNovelFavoriteIds, ['novel-1']);
    expect(find.text('已收藏'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-novel-favorite')));
    await tester.pumpAndSettle();
    expect(api.requestedNovelFavoriteIds, ['novel-1', 'novel-1']);
    expect(find.text('收藏'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel favorite prompts login for a guest', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        JmNovelDetailPage(novel: _novelSummary('novel-guest', '游客小说')),
        apiOverride: api,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('jm-novel-favorite')));
    await tester.pumpAndSettle();
    expect(find.text('登录禁漫账号'), findsOneWidget);
    expect(api.requestedNovelFavoriteIds, isEmpty);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-novel-like')));
    await tester.pumpAndSettle();
    expect(find.text('登录禁漫账号'), findsOneWidget);
    expect(api.requestedLikeIds, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel comments load more and send a comment', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        JmNovelDetailPage(novel: _novelSummary('novel-comments', '评论小说')),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('jm-novel-comments')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('jm-comments-sheet')), findsOneWidget);
    expect(find.text('第一条小说评论'), findsOneWidget);
    expect(find.text('加载更多评论'), findsOneWidget);
    expect(api.requestedForumNovelIds, ['novel-comments']);

    await tester.tap(find.text('加载更多评论'));
    await tester.pumpAndSettle();
    expect(api.requestedForumPages, [1, 2]);
    expect(find.text('第二条小说评论'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('jm-comment-input')),
      '测试小说评论',
    );
    await tester.tap(find.byKey(const ValueKey('jm-comment-send')));
    await tester.pumpAndSettle();
    expect(api.postedComments, ['测试小说评论']);
    expect(api.requestedForumPages, [1, 2, 1]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel comments expand replies and send a targeted reply', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        JmNovelDetailPage(novel: _novelSummary('novel-comments', '评论小说')),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('jm-novel-comments')));
    await tester.pumpAndSettle();
    expect(find.text('查看 1 条回复'), findsOneWidget);
    expect(find.text('第一条回复'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('jm-comment-replies-comment-1')),
    );
    await tester.pumpAndSettle();
    expect(find.text('第一条回复'), findsOneWidget);
    expect(find.text('收起回复'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('jm-comment-reply-comment-1')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-comment-reply-target')),
      findsOneWidget,
    );
    expect(find.text('正在回复 @读者一'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('jm-comment-input')),
      '回复测试内容',
    );
    await tester.tap(find.byKey(const ValueKey('jm-comment-send')));
    await tester.pumpAndSettle();
    expect(api.postedComments, ['回复测试内容']);
    expect(api.postedReplyTargets, ['comment-1']);
    expect(find.byKey(const ValueKey('jm-comment-reply-target')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('owned reply deletion uses the reply CID', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        JmNovelDetailPage(novel: _novelSummary('novel-comments', '评论小说')),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('jm-novel-comments')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('jm-comment-replies-comment-1')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-comment-delete-reply-1')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('jm-comment-delete-reply-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-comment-delete-confirm')));
    await tester.pumpAndSettle();
    expect(api.deletedCommentIds, ['reply-1']);
    expect(api.requestedForumPages, [1, 1]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('owned comment deletion asks for confirmation and refreshes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        JmNovelDetailPage(novel: _novelSummary('novel-comments', '评论小说')),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('jm-novel-comments')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-comment-delete-comment-1')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('jm-comment-delete-comment-1')));
    await tester.pumpAndSettle();
    expect(find.text('删除评论？'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-comment-delete-confirm')));
    await tester.pumpAndSettle();

    expect(api.deletedCommentIds, ['comment-1']);
    expect(find.text('第一条小说评论'), findsNothing);
    expect(api.requestedForumPages, [1, 1]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel comments pause on load-more failure and retry', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi(failCommentPageTwo: true);
    await tester.pumpWidget(
      await _app(
        JmNovelDetailPage(novel: _novelSummary('novel-comments', '评论小说')),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-novel-comments')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('加载更多评论'));
    await tester.pumpAndSettle();
    expect(find.text('加载失败，点此重试'), findsOneWidget);
    expect(api.requestedForumPages, [1, 2]);

    api.failCommentPageTwo = false;
    await tester.tap(find.text('加载失败，点此重试'));
    await tester.pumpAndSettle();
    expect(api.requestedForumPages, [1, 2, 2]);
    expect(find.text('第二条小说评论'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel comment sending prompts login for a guest', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        JmNovelDetailPage(novel: _novelSummary('novel-comments', '评论小说')),
        apiOverride: api,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-novel-comments')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('jm-comment-input')),
      '游客评论',
    );
    await tester.tap(find.byKey(const ValueKey('jm-comment-send')));
    await tester.pumpAndSettle();
    expect(find.text('登录禁漫账号'), findsOneWidget);
    expect(api.postedComments, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('novel detail favorite controls fit compact phones', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedNovelApi();
    await tester.pumpWidget(
      await _app(
        JmNovelDetailPage(novel: _novelSummary('novel-compact', '紧凑屏小说')),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('jm-novel-favorite')), findsOneWidget);
    expect(find.text('开始阅读'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new search wins even when the old request finishes later', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _DelayedSearchApi();
    await tester.pumpWidget(
      await _app(const JmSearchPage(initialQuery: 'old'), apiOverride: api),
    );
    await tester.pump();

    expect(api.requests.keys, ['old']);
    await tester.enterText(find.byType(TextField), 'new');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(api.requests.keys, ['old', 'new']);
    api.requests['new']!.complete(
      const JmSearchResult(items: [_comic], total: 1, page: 1, query: 'new'),
    );
    await tester.pumpAndSettle();
    expect(find.text(_comic.name), findsOneWidget);

    api.requests['old']!.complete(
      const JmSearchResult(items: [], total: 0, page: 1, query: 'old'),
    );
    await tester.pumpAndSettle();
    expect(find.text(_comic.name), findsOneWidget);
  });

  testWidgets('search latest shows only the count actually loaded', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _app(const JmSearchPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('最新上架'));
    await tester.pumpAndSettle();

    expect(find.text('1000000 个结果'), findsNothing);
    expect(find.text('已加载 1 部作品'), findsOneWidget);
    expect(find.text(_comic.name), findsOneWidget);
  });

  testWidgets('search latest loads short pages until an empty response', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedSearchLatestApi();
    await tester.pumpWidget(
      await _app(
        const JmSearchPage(),
        apiOverride: api,
        initialValues: {JmPreferenceKeys.infiniteScroll: false},
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('最新上架'));
    await tester.pumpAndSettle();

    final loadMore = find.text('加载更多');
    for (var page = 2; page <= 3; page++) {
      await tester.ensureVisible(loadMore);
      await tester.tap(loadMore);
      await tester.pumpAndSettle();
      expect(api.requestedPages.last, page);
    }
    expect(api.requestedPages, [1, 2, 3]);
    expect(find.text('下一页作品'), findsOneWidget);
    expect(find.text('已加载 2 部作品'), findsOneWidget);
    expect(loadMore, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty keyword results can return to search suggestions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _DelayedSearchApi();
    await tester.pumpWidget(await _app(const JmSearchPage(), apiOverride: api));
    await tester.pumpAndSettle();

    const query = '没有匹配的标题';
    final field = find.byType(TextField);
    await tester.enterText(field, query);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    api.requests[query]!.complete(
      const JmSearchResult(items: [], total: 0, page: 1, query: query),
    );
    await tester.pumpAndSettle();

    expect(find.text('输入关键词开始搜索'), findsNothing);
    expect(find.text('没有找到作品'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, query);
    await tester.tap(find.text('返回搜索建议'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text('最近搜索'), findsOneWidget);
    expect(find.text(query), findsOneWidget);
    expect(find.text('热门标签'), findsOneWidget);
    expect(api.requests.keys, [query]);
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

  testWidgets('home shows local video continue watching and removes it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entry = JmVideoHistoryEntry(
      contentId: 'home-video',
      title: '首页继续观看',
      poster: '',
      videoType: 'movie',
      position: const Duration(seconds: 45),
      duration: const Duration(minutes: 2),
      updatedAt: 1,
    );
    await tester.pumpWidget(
      await _app(
        const JmHomePage(),
        initialValues: {
          JmVideoHistoryStore.storageKey: jsonEncode([entry.toJson()]),
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -520),
    );
    await tester.pumpAndSettle();

    expect(find.text('继续观看'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('jm-movie-history-home-video')),
      findsOneWidget,
    );
    expect(find.text('首页继续观看'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('jm-movie-history-remove-home-video')),
    );
    await tester.pumpAndSettle();
    expect(find.text('继续观看'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop home exposes the video continue rail', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entry = JmVideoHistoryEntry(
      contentId: 'desktop-home-video',
      title: '桌面继续观看',
      poster: '',
      videoType: 'video',
      position: const Duration(seconds: 55),
      duration: const Duration(minutes: 3),
      updatedAt: 2,
    );
    await tester.pumpWidget(
      await _app(
        const JmHomePage(),
        initialValues: {
          JmVideoHistoryStore.storageKey: jsonEncode([entry.toJson()]),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('继续观看'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('jm-movie-history-desktop-home-video')),
      findsOneWidget,
    );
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

  testWidgets('favorite detail can move to a comic folder', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _FavoriteFolderDetailApi();
    await tester.pumpWidget(
      await _app(
        const JmDetailPage(id: '350234'),
        apiOverride: api,
        initialValues: _novelLoggedInPreferences,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    expect(find.text('移动到收藏夹'), findsOneWidget);
    await tester.tap(find.text('移动到收藏夹'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-comic-folder-picker')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('jm-comic-folder-choice-folder-1')),
    );
    await tester.pumpAndSettle();
    expect(api.edits.last['type'], 'move');
    expect(api.edits.last['folder_id'], 'folder-1');
    expect(api.edits.last['folder_name'], '剧情收藏');
    expect(api.edits.last['aid'], '350234');
    expect(tester.takeException(), isNull);
  });
}
