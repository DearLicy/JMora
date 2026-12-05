import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/auth/jm_preferences_controller.dart';
import 'package:jmora/jm/models/jm_creator_models.dart';
import 'package:jmora/jm/pages/creator_pages.dart';
import 'package:jmora/jm/pages/profile_page.dart';
import 'package:jmora/jm/services/jm_announcement_service.dart';
import 'package:jmora/jm/theme/jm_theme.dart';

const _author = JmCreatorAuthor(
  id: '7118',
  name: 'SirensParadise',
  updateDate: '248 天 前',
  avatar: '',
  background: '',
);

const _work = JmCreatorWork(
  id: '1100557',
  title: 'Room Service',
  image: '',
  date: '2026-04-01',
  platformName: 'patreon',
  authorName: 'SirensParadise',
  authorId: '7118',
);

const _relatedWork = JmCreatorWork(
  id: '1100558',
  title: 'Related work',
  image: '',
  date: '2026-03-20',
  platformName: 'patreon',
  authorName: 'SirensParadise',
  authorId: '7118',
);

const _filters = JmCreatorFilters(
  languages: ['原文', '中文'],
  sources: [
    JmCreatorFilterOption(value: 'patreon', label: 'Patreon'),
    JmCreatorFilterOption(value: 'boosty', label: 'Boosty'),
  ],
);

class _CreatorApi extends JmApi {
  _CreatorApi({this.failAuthors = false, this.failWorkInfo = false});

  bool failAuthors;
  bool failWorkInfo;
  final List<String> requestedSources = [];
  final List<String> requestedLanguages = [];
  int authorRequests = 0;

  @override
  Future<JmCreatorAuthorPage> getCreatorAuthors({int page = 1}) async {
    authorRequests++;
    if (failAuthors) throw const JmApiException('创作库暂时不可用');
    return JmCreatorAuthorPage(items: const [_author], total: 1, page: page);
  }

  @override
  Future<JmCreatorWorkListPage> getCreatorWorks({
    int page = 1,
    String language = '',
    String source = '',
  }) async {
    requestedSources.add(source);
    final item = source == 'patreon'
        ? const JmCreatorWork(
            id: '1100557',
            title: 'Patreon 作品',
            image: '',
            date: '2026-04-01',
            platformName: 'patreon',
            authorName: 'SirensParadise',
            authorId: '7118',
          )
        : _work;
    return JmCreatorWorkListPage(
      items: [item],
      filters: _filters,
      total: 1,
      page: page,
    );
  }

  @override
  Future<JmCreatorProfile> getCreatorProfile({
    required String creatorId,
    String language = '',
    String source = '',
  }) async {
    requestedLanguages.add(language);
    return JmCreatorProfile(
      creatorId: creatorId,
      authorName: 'SirensParadise',
      workTitle: 'Room Service',
      workDate: '2026-04-01',
      avatar: '',
      background: '',
      sponsors: const [
        JmCreatorSponsor(
          title: 'Patreon',
          url: 'https://patreon.example.test',
          image: '',
          description: '',
        ),
      ],
      relatedWorks: const [_relatedWork],
      filters: _filters,
    );
  }

  @override
  Future<JmCreatorWorkInfo> getCreatorWorkInfo({required String workId}) async {
    if (failWorkInfo) throw const JmApiException('相关作品读取失败');
    return JmCreatorWorkInfo(
      id: workId,
      title: 'Room Service',
      workDate: '2026-04-01',
      authorName: 'SirensParadise',
      relatedWorks: const [_relatedWork],
    );
  }

  @override
  Future<JmCreatorWorkDetail> getCreatorWorkDetail({
    required String workId,
  }) async {
    return JmCreatorWorkDetail(
      id: workId,
      name: 'Room Service',
      contentHtml: '<p>公开说明</p>',
      totalPage: 2,
      images: const [
        JmCreatorImage(page: 1, url: ''),
        JmCreatorImage(page: 2, url: ''),
      ],
      relatedWorks: const [_relatedWork],
      workDate: '2026-04-01',
      authorName: 'SirensParadise',
    );
  }
}

class _PagedCreatorApi extends _CreatorApi {
  bool failNextPage = true;
  final List<int> authorPages = [];

  @override
  Future<JmCreatorAuthorPage> getCreatorAuthors({int page = 1}) async {
    authorPages.add(page);
    if (page == 2 && failNextPage) {
      throw const JmApiException('更多作者加载失败');
    }
    final items = switch (page) {
      1 => List.generate(
        4,
        (index) => JmCreatorAuthor(
          id: 'author-$index',
          name: 'Author ${index + 1}',
          updateDate: '',
          avatar: '',
          background: '',
        ),
      ),
      2 => List.generate(
        2,
        (index) => JmCreatorAuthor(
          id: 'author-${index + 4}',
          name: 'Author ${index + 5}',
          updateDate: '',
          avatar: '',
          background: '',
        ),
      ),
      _ => const <JmCreatorAuthor>[],
    };
    return JmCreatorAuthorPage(items: items, total: 6, page: page);
  }
}

class _RaceCreatorApi extends _CreatorApi {
  @override
  Future<JmCreatorWorkListPage> getCreatorWorks({
    int page = 1,
    String language = '',
    String source = '',
  }) async {
    requestedSources.add(source);
    await Future<void>.delayed(
      Duration(milliseconds: source == 'boosty' ? 90 : 8),
    );
    return JmCreatorWorkListPage(
      items: [
        JmCreatorWork(
          id: 'race-$source',
          title: source.isEmpty ? '全部作品' : '$source 作品',
          image: '',
          date: '',
          platformName: source,
          authorName: 'Tester',
          authorId: '1',
        ),
      ],
      filters: _filters,
      total: 1,
      page: page,
    );
  }
}

class _EmptyCreatorApi extends _CreatorApi {
  @override
  Future<JmCreatorAuthorPage> getCreatorAuthors({int page = 1}) async {
    return JmCreatorAuthorPage(items: const [], total: 0, page: page);
  }

  @override
  Future<JmCreatorWorkListPage> getCreatorWorks({
    int page = 1,
    String language = '',
    String source = '',
  }) async {
    return const JmCreatorWorkListPage(
      items: [],
      filters: JmCreatorFilters(languages: [], sources: []),
      total: 0,
      page: 1,
    );
  }
}

Future<Widget> _buildApp(Widget page, JmApi api) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final app = JmAppController(prefs, api);
  final theme = JmThemeController(prefs);
  final preferences = JmPreferencesController(prefs);
  final announcements = JmAnnouncementController(
    prefs,
    fetcher: (_) async => null,
  );
  return MultiProvider(
    providers: [
      Provider<JmApi>.value(value: api),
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
  testWidgets('creator library switches sections and filters works', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _CreatorApi();
    await tester.pumpWidget(await _buildApp(const JmCreatorsPage(), api));
    await tester.pumpAndSettle();

    expect(find.text('SirensParadise'), findsOneWidget);
    expect(find.text('作者'), findsOneWidget);
    await tester.tap(find.text('创作'));
    await tester.pumpAndSettle();
    expect(find.text('Room Service'), findsOneWidget);

    await tester.tap(find.text('Patreon'));
    await tester.pumpAndSettle();
    expect(api.requestedSources.last, 'patreon');
    expect(find.text('Patreon 作品'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creator detail applies language filters and opens works', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _CreatorApi();
    await tester.pumpWidget(
      await _buildApp(const JmCreatorDetailPage(creatorId: '7118'), api),
    );
    await tester.pumpAndSettle();

    expect(find.text('SirensParadise'), findsWidgets);
    expect(find.text('Related work'), findsOneWidget);
    expect(find.text('Patreon'), findsWidgets);
    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();
    expect(api.requestedLanguages.last, '中文');
    expect(find.text('Related work'), findsOneWidget);

    await tester.tap(find.text('Related work'));
    await tester.pumpAndSettle();
    expect(find.text('Room Service'), findsWidgets);
    expect(find.text('公开说明'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creator work opens the immersive image gallery', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _CreatorApi();
    await tester.pumpWidget(
      await _buildApp(
        const JmCreatorWorkPage(workId: '1100557', summary: _work),
        api,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Room Service'), findsWidgets);
    expect(find.text('作品图片'), findsOneWidget);
    await tester.tap(find.text('浏览'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creator work stays usable when related info fails', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _CreatorApi(failWorkInfo: true);
    await tester.pumpWidget(
      await _buildApp(
        const JmCreatorWorkPage(workId: '1100557', summary: _work),
        api,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('公开说明'), findsOneWidget);
    expect(find.text('作品图片'), findsOneWidget);
    expect(find.text('相关作品读取失败'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creator detail and work pages fit compact and desktop widths', (
    tester,
  ) async {
    final api = _CreatorApi();
    for (final size in const [Size(320, 744), Size(1440, 900)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        await _buildApp(const JmCreatorDetailPage(creatorId: '7118'), api),
      );
      await tester.pumpAndSettle();
      expect(find.text('SirensParadise'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        await _buildApp(
          const JmCreatorWorkPage(workId: '1100557', summary: _work),
          api,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('作品图片'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    addTearDown(() => tester.binding.setSurfaceSize(null));
  });

  testWidgets('creator author error can retry in place', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _CreatorApi(failAuthors: true);
    await tester.pumpWidget(await _buildApp(const JmCreatorsPage(), api));
    await tester.pumpAndSettle();

    expect(find.text('创作库暂时不可用'), findsOneWidget);
    api.failAuthors = false;
    await tester.tap(find.text('重新加载'));
    await tester.pumpAndSettle();
    expect(find.text('SirensParadise'), findsOneWidget);
    expect(api.authorRequests, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creator library remains responsive at phone and desktop sizes', (
    tester,
  ) async {
    final api = _CreatorApi();
    for (final size in const [
      Size(320, 744),
      Size(390, 844),
      Size(1440, 900),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(await _buildApp(const JmCreatorsPage(), api));
      await tester.pumpAndSettle();
      expect(find.text('SirensParadise'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    addTearDown(() => tester.binding.setSurfaceSize(null));
  });

  testWidgets('creator pagination pauses on failure and retries same page', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedCreatorApi();
    await tester.pumpWidget(await _buildApp(const JmCreatorsPage(), api));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('加载更多失败，点此重试'), findsOneWidget);

    api.failNextPage = false;
    await tester.tap(find.text('加载更多失败，点此重试'));
    await tester.pumpAndSettle();
    expect(api.authorPages, [1, 2, 2]);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Author 5'), findsOneWidget);
    expect(find.text('Author 6'), findsOneWidget);
    expect(find.text('已经到底了 · 共 6 个'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creator source switching ignores stale responses', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _RaceCreatorApi();
    await tester.pumpWidget(
      await _buildApp(const JmCreatorsPage(initialSection: 1), api),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Boosty'));
    await tester.pump(const Duration(milliseconds: 5));
    await tester.tap(find.text('Patreon'));
    await tester.pumpAndSettle();

    expect(api.requestedSources, ['', 'boosty', 'patreon']);
    expect(find.text('patreon 作品'), findsOneWidget);
    expect(find.text('boosty 作品'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('creator library shows distinct empty states', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _EmptyCreatorApi();
    await tester.pumpWidget(await _buildApp(const JmCreatorsPage(), api));
    await tester.pumpAndSettle();
    expect(find.text('暂时没有创作者'), findsOneWidget);

    await tester.tap(find.text('创作'));
    await tester.pumpAndSettle();
    expect(find.text('这个来源暂时没有作品'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile discovery opens the creator library', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _CreatorApi();
    await tester.pumpWidget(await _buildApp(const JmProfilePage(), api));
    await tester.pumpAndSettle();

    expect(find.text('创作'), findsOneWidget);
    await tester.ensureVisible(find.text('创作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('创作'));
    await tester.pumpAndSettle();
    expect(find.text('创作库'), findsOneWidget);
    expect(find.text('SirensParadise'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
