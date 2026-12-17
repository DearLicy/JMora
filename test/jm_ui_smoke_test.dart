import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/auth/jm_app_controller.dart';
import 'package:jmora/jm/auth/jm_preferences_controller.dart';
import 'package:jmora/jm/models/jm_extended_models.dart';
import 'package:jmora/jm/models/jm_models.dart';
import 'package:jmora/jm/pages/bonus_page.dart' as bonus_page;
import 'package:jmora/jm/pages/home_page.dart';
import 'package:jmora/jm/pages/profile_page.dart';
import 'package:jmora/jm/pages/reader_page.dart';
import 'package:jmora/jm/pages/root_shell.dart';
import 'package:jmora/jm/pages/settings_page.dart';
import 'package:jmora/jm/pages/tasks_page.dart';
import 'package:jmora/jm/pages/tag_block_page.dart';
import 'package:jmora/jm/services/jm_announcement_service.dart';
import 'package:jmora/jm/theme/jm_theme.dart';
import 'package:jmora/jm/widgets/jm_feature_strip.dart';
import 'package:jmora/jm/widgets/jm_ui.dart';
import 'package:jmora/jm/widgets/jm_widgets.dart';

Future<Widget> _buildTestApp(
  Widget page, {
  Map<String, Object> initialValues = const {},
  JmApi? apiOverride,
}) async {
  SharedPreferences.setMockInitialValues(initialValues);
  final prefs = await SharedPreferences.getInstance();
  final api = apiOverride ?? JmApi();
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

class _LoggedProfileApi extends JmApi {
  final List<String> requestedFavoriteFolders = [];

  @override
  Future<JmDailyData> getDaily(String uid) async {
    final today = DateTime.now().day;
    return JmDailyData(
      dailyId: 'daily-test',
      eventName: '每日签到',
      threeDaysCoin: 1,
      threeDaysExp: 1,
      sevenDaysCoin: 2,
      sevenDaysExp: 2,
      progress: '1',
      record: [JmDailyCell(day: today, signed: true, bonus: false)],
      makeupUsed: 1,
      makeupLimit: 5,
      makeupAvailable: true,
      background: '',
    );
  }

  @override
  Future<int> getUnreadNotificationCount() async => 4;

  @override
  Future<JmPagedComics> getFavorites({
    int page = 1,
    String folderId = '0',
  }) async {
    requestedFavoriteFolders.add(folderId);
    return const JmPagedComics(items: [], total: 0, page: 1);
  }

  @override
  Future<List<JmFavoriteFolder>> getFavoriteFolders() async => const [
    JmFavoriteFolder(id: 'folder-1', name: '剧情收藏', count: 12),
    JmFavoriteFolder(id: 'folder-2', name: '画风收藏', count: 8),
  ];

  @override
  Future<JmPagedComics> getWatchList({int page = 1}) async =>
      const JmPagedComics(items: [], total: 0, page: 1);
}

class _FolderErrorProfileApi extends _LoggedProfileApi {
  @override
  Future<List<JmFavoriteFolder>> getFavoriteFolders() async {
    throw const JmApiException('收藏夹暂时不可用');
  }
}

class _FolderSwitchErrorProfileApi extends _LoggedProfileApi {
  @override
  Future<JmPagedComics> getFavorites({
    int page = 1,
    String folderId = '0',
  }) async {
    if (folderId != '0') throw const JmApiException('收藏夹读取失败');
    return const JmPagedComics(items: [], total: 0, page: 1);
  }
}

const _pagedComicOne = JmComicSummary(
  id: 'paged-1',
  name: '分页漫画一',
  author: '作者一',
  description: '',
  coverUrl: '',
  category: '',
  subCategory: '',
  updateAt: 0,
  addDate: '',
  isFavorite: true,
  liked: false,
);

const _pagedComicTwo = JmComicSummary(
  id: 'paged-2',
  name: '分页漫画二',
  author: '作者二',
  description: '',
  coverUrl: '',
  category: '',
  subCategory: '',
  updateAt: 0,
  addDate: '',
  isFavorite: true,
  liked: false,
);

class _PagedProfileApi extends _LoggedProfileApi {
  _PagedProfileApi({this.failPageTwo = false});

  bool failPageTwo;
  final List<int> requestedPages = [];
  final List<int> requestedWatchPages = [];

  @override
  Future<List<JmFavoriteFolder>> getFavoriteFolders() async => const [];

  @override
  Future<JmPagedComics> getFavorites({
    int page = 1,
    String folderId = '0',
  }) async {
    requestedPages.add(page);
    if (page == 2 && failPageTwo) {
      throw const JmApiException('第二页读取失败');
    }
    final items = switch (page) {
      1 => const [_pagedComicOne],
      2 => const [_pagedComicOne, _pagedComicTwo],
      _ => const <JmComicSummary>[],
    };
    return JmPagedComics(items: items, total: 2, page: page);
  }

  @override
  Future<JmPagedComics> getWatchList({int page = 1}) async {
    requestedWatchPages.add(page);
    final items = switch (page) {
      1 => const [_pagedComicOne],
      2 => const [_pagedComicTwo],
      _ => const <JmComicSummary>[],
    };
    return JmPagedComics(items: items, total: 2, page: page);
  }
}

class _ComicFolderApi extends _LoggedProfileApi {
  final folders = <JmFavoriteFolder>[
    const JmFavoriteFolder(id: 'folder-1', name: '剧情收藏', count: 12),
    const JmFavoriteFolder(id: 'folder-2', name: '画风收藏', count: 8),
  ];
  final edits = <Map<String, String>>[];

  @override
  Future<List<JmFavoriteFolder>> getFavoriteFolders() async =>
      List<JmFavoriteFolder>.of(folders);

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
    if (type == 'add') {
      folders.add(
        JmFavoriteFolder(
          id: 'folder-${folders.length + 1}',
          name: folderName,
          count: 0,
        ),
      );
    } else if (type == 'edit') {
      final index = folders.indexWhere((folder) => folder.id == folderId);
      if (index >= 0) {
        folders[index] = JmFavoriteFolder(
          id: folderId,
          name: folderName,
          count: folders[index].count,
        );
      }
    } else if (type == 'del') {
      folders.removeWhere((folder) => folder.id == folderId);
    }
    return JmFavoriteResult(
      status: 'ok',
      type: switch (type) {
        'add' => JmFavoriteType.add,
        'edit' => JmFavoriteType.edit,
        'move' => JmFavoriteType.move,
        'del' => JmFavoriteType.remove,
        _ => JmFavoriteType.unknown,
      },
      message: 'ok',
    );
  }
}

class _TasksApi extends JmApi {
  bool badgesOwned = false;
  bool failPurchase = false;
  final List<String> requestedTaskQueries = [];
  final List<String> selectedTaskIds = [];
  final List<String> purchasedTaskIds = [];

  @override
  Future<JmTaskPage> getTasks({
    String type = 'title',
    String filter = 'my',
  }) async {
    requestedTaskQueries.add('$type:${filter.isEmpty ? 'default' : filter}');
    final List<JmTaskItem> items = switch (type) {
      'title' => const [
        JmTaskItem(
          id: 'title-1',
          name: '等級3',
          type: 'title',
          content: '呢喃的歌聲',
          done: true,
        ),
        JmTaskItem(
          id: 'title-2',
          name: '等級2',
          type: 'title',
          content: '水面上的小草',
          done: true,
        ),
        JmTaskItem(
          id: 'title-3',
          name: '等級0',
          type: 'title',
          content: '靜默的石頭',
          done: false,
        ),
      ],
      'badge' when filter == 'all' || badgesOwned => [
        JmTaskItem(
          id: 'badge-1',
          name: '史萊姆王',
          type: 'badge',
          content: '',
          coin: 400,
          done: badgesOwned,
        ),
      ],
      'badge' => const [],
      'coin' => const [
        JmTaskItem(
          id: 'coin-1',
          name: '每日廣告點擊',
          type: 'coin',
          content: '5',
          current: 0,
          target: 6,
          done: true,
        ),
      ],
      _ => const [
        JmTaskItem(
          id: 'exp-1',
          name: '註冊',
          type: 'exp',
          content: '10',
          current: 1,
          target: 1,
          progress: 1,
          done: true,
        ),
      ],
    };
    return JmTaskPage(items: items, message: '');
  }

  @override
  Future<JmFavoriteResult> purchaseTaskItem({required String taskId}) async {
    purchasedTaskIds.add(taskId);
    if (failPurchase) throw const JmApiException('徽章购买失败');
    badgesOwned = true;
    return const JmFavoriteResult(
      status: 'ok',
      type: JmFavoriteType.unknown,
      message: '徽章购买成功',
    );
  }

  @override
  Future<JmFavoriteResult> changeTaskSelection({
    required String type,
    required String taskId,
  }) async {
    selectedTaskIds.add('$type:$taskId');
    return const JmFavoriteResult(
      status: 'ok',
      type: JmFavoriteType.unknown,
      message: '称号已更新',
    );
  }
}

class _BonusApi extends JmApi {
  _BonusApi({this.failDraw = false});

  final bool failDraw;
  final List<String> drawRequests = [];
  int remain = 50;

  JmBonus get bonus => JmBonus(
    id: 'bonus-1',
    title: '测试一番赏',
    content: '官方活动测试',
    image: '',
    href: 'https://example.test/bonus',
    cost: 200,
    tenCost: 1800,
    total: 100,
    remain: remain,
    startAt: '2026-12-01',
    endAt: '2026-12-31',
    soldOut: remain <= 0,
  );

  @override
  Future<JmBonusPage> getBonuses({int page = 1}) async =>
      JmBonusPage(items: [bonus], total: 1, page: page);

  @override
  Future<JmBonusDetail> getBonus(String id) async =>
      JmBonusDetail(item: bonus, related: const []);

  @override
  Future<JmBonusDrawResult> drawBonus({
    required String id,
    required int times,
  }) async {
    drawRequests.add('$id:$times');
    if (failDraw) throw const JmApiException('抽取失败');
    remain -= times;
    return JmBonusDrawResult(
      serials: const ['JM-ABC-123', 'JM-DEF-456'],
      coin: 800,
      sold: 100 - remain,
      remain: remain,
      recordId: 'record-1',
      drawTime: '2026-12-05 17:00:00',
    );
  }
}

class _TagBlockApi extends JmApi {
  _TagBlockApi({required this.level, this.failSave = false});

  final int level;
  final bool failSave;
  Set<String> blocked = {'同人'};
  final List<List<String>> savedTags = [];

  JmTagBlockSetting get setting => JmTagBlockSetting(
    editable: level >= 8,
    unlocked: level >= 8,
    level: level,
    levelOk: level >= 8,
    lockReason: level >= 8 ? '' : '等级 8 开放使用',
    lastConfirmAt: '2026-12-01 12:00:00',
    nextEditableAt: '2026-12-02 12:00:00',
    confirmNextPreview: '2026-12-02 12:00:00',
    updatedAtDisplay: '2026-12-01 12:00:00',
    savedTags: blocked.toList(growable: false),
    tagList: [
      JmTagBlockItem(tag: '同人', blocked: blocked.contains('同人')),
      JmTagBlockItem(tag: '短篇', blocked: blocked.contains('短篇')),
    ],
  );

  @override
  Future<JmTagBlockSetting> getTagBlockSetting() async => setting;

  @override
  Future<JmFavoriteResult> updateTagBlockSetting({
    required List<String> tags,
  }) async {
    savedTags.add(List<String>.of(tags));
    if (failSave) throw const JmApiException('标签屏蔽保存失败');
    blocked = tags.toSet();
    return const JmFavoriteResult(
      status: 'ok',
      type: JmFavoriteType.unknown,
      message: '设置成功',
    );
  }
}

Future<void> _sendControlShortcut(
  WidgetTester tester,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}

void _useDesktopTestView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1440, 900);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

bool _tabVisible(WidgetTester tester, int index) {
  final finder = find.byKey(const ValueKey('jm-root-pages'));
  if (finder.evaluate().isEmpty) return false;
  final controller = tester.widget<PageView>(finder).controller;
  final page = controller?.page;
  return page != null && (page - index).abs() < 0.01;
}

void main() {
  testWidgets('root navigation keeps exactly four primary destinations', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.light),
        home: Scaffold(
          bottomNavigationBar: JmAppBottomBar(
            index: 0,
            items: JmRootShell.navigationItems,
            onSelected: (index) => selected = index,
          ),
        ),
      ),
    );

    expect(JmRootShell.navigationItems, hasLength(4));
    expect(find.text('首页'), findsOneWidget);
    expect(find.text('分类'), findsOneWidget);
    expect(find.text('影片'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);
    expect(find.text('搜索'), findsNothing);
    expect(find.text('书架'), findsNothing);
    expect(tester.getSize(find.byType(JmAppBottomBar)).height, lessThan(120));

    await tester.tap(find.byKey(const ValueKey('jm-nav-item-1')));
    expect(selected, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home header exposes search and message entries', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var openedSearch = false;
    var openedMessages = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.light),
        home: Scaffold(
          body: JmHomeHeader(
            onSearch: () => openedSearch = true,
            onMessages: () => openedMessages = true,
            unread: 2,
          ),
        ),
      ),
    );

    expect(find.text('JMora'), findsOneWidget);
    expect(find.text('搜索漫画、作者或 JM 号'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-home-search')));
    await tester.tap(find.byKey(const ValueKey('jm-home-messages')));
    expect(openedSearch, isTrue);
    expect(openedMessages, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home header and three shortcuts fit at phone width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.light),
        home: Scaffold(
          body: Column(
            children: [
              JmHomeHeader(onSearch: () {}, onMessages: () {}, unread: 0),
              const JmPrimaryShortcutStrip(),
            ],
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('jm-home-shortcut-weekly')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('jm-home-shortcut-community')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('jm-home-shortcut-tasks')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty state keeps long network errors scrollable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.light),
        home: Scaffold(
          body: JmEmptyState(
            title: '网络没有接住这次请求',
            message: List.filled(40, '线路暂时不可用，请稍后重试。').join('\n'),
            action: FilledButton(onPressed: () {}, child: const Text('重新加载')),
          ),
        ),
      ),
    );

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -180),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader chrome uses compact responsive dark controls', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var back = 0;
    var settings = 0;
    var mode = 0;
    var fit = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildJmTheme(Brightness.dark),
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Colors.black),
              JmReaderTopBar(
                visible: true,
                title: '第 1 话',
                chapter: '雨夜',
                page: 1,
                total: 2,
                onBack: () => back++,
                onSettings: () => settings++,
                onChapters: () {},
              ),
              JmReaderBottomBar(
                visible: true,
                page: 1,
                total: 2,
                progress: 0.35,
                horizontal: false,
                fitWidth: true,
                onProgressStart: () {},
                onProgressChanged: (_) {},
                onProgressEnd: () {},
                onToggleMode: () => mode++,
                onToggleFit: () => fit++,
                onSettings: () => settings++,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('jm-reader-back')), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-reader-settings')), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-reader-progress')), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-reader-mode')), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('jm-reader-back'))).dy,
      lessThan(32),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('jm-reader-top-panel'))).height,
      lessThan(120),
    );
    expect(
      find.byKey(const ValueKey('jm-reader-bottom-panel')),
      findsOneWidget,
    );
    final bottomPanel = tester.widget<Container>(
      find.byKey(const ValueKey('jm-reader-bottom-panel')),
    );
    final bottomDecoration = bottomPanel.decoration! as BoxDecoration;
    expect(bottomDecoration.gradient, isNull);
    expect(bottomDecoration.color, const Color(0xF5101013));
    expect(
      bottomDecoration.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(24)),
    );
    expect(
      Theme.of(
        tester.element(find.byKey(const ValueKey('jm-reader-settings'))),
      ).brightness,
      Brightness.dark,
    );

    await tester.tap(find.byKey(const ValueKey('jm-reader-back')));
    await tester.tap(find.byKey(const ValueKey('jm-reader-settings')));
    await tester.tap(find.byKey(const ValueKey('jm-reader-mode')));
    await tester.tap(find.byKey(const ValueKey('jm-reader-fit')));
    expect(back, 1);
    expect(settings, 1);
    expect(mode, 1);
    expect(fit, 1);
    expect(find.text('雨夜'), findsOneWidget);
    expect(find.text('切换翻页'), findsOneWidget);
    expect(find.text('适应宽度'), findsOneWidget);
    for (final key in const [
      'jm-reader-mode',
      'jm-reader-fit',
      'jm-reader-tool-settings',
    ]) {
      expect(
        tester.getSize(find.byKey(ValueKey(key))).height,
        greaterThanOrEqualTo(48),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader bottom bar adapts without overflow on all app layouts', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in const [
      Size(320, 568),
      Size(844, 390),
      Size(1440, 900),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildJmTheme(Brightness.dark),
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Align(
              alignment: Alignment.bottomCenter,
              child: JmReaderBottomBar(
                visible: true,
                page: 18,
                total: 50,
                progress: 17 / 49,
                horizontal: true,
                fitWidth: false,
                onProgressStart: () {},
                onProgressChanged: (_) {},
                onProgressEnd: () {},
                onToggleMode: () {},
                onToggleFit: () {},
                onSettings: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: '$size');
      expect(find.text('切换纵向'), findsOneWidget);
      expect(find.text('适应高度'), findsOneWidget);
      expect(find.text('35%'), findsOneWidget);
      for (final key in const [
        'jm-reader-mode',
        'jm-reader-fit',
        'jm-reader-tool-settings',
      ]) {
        expect(
          tester.getSize(find.byKey(ValueKey(key))).height,
          greaterThanOrEqualTo(44),
          reason: '$size $key',
        );
      }
    }
  });

  testWidgets('profile page is usable at phone width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _buildTestApp(const JmProfilePage()));
    await tester.pumpAndSettle();

    expect(find.text('登录 JM 账号'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);
    expect(find.text('我的内容'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('常用服务'), 280);
    expect(find.text('常用服务'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('发现更多'), 280);
    expect(find.text('发现更多'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('logged-in profile shows account metrics and services', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const user = JmUser(
      uid: '9001',
      username: '测试用户',
      email: '',
      photo: '',
      coin: 1280,
      level: 7,
      levelName: 'Lv.7',
      exp: 120,
      nextLevelExp: 200,
      expPercent: 60,
      favorites: 23,
      favoriteLimit: 100,
      adFree: true,
      badges: ['PLUS'],
      session: 'session-test',
      token: 'token-test',
    );
    final api = _LoggedProfileApi();
    await tester.pumpWidget(
      await _buildTestApp(
        const JmProfilePage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('测试用户'), findsOneWidget);
    expect(find.text('UID 9001'), findsOneWidget);
    expect(find.text('今日已签'), findsOneWidget);
    expect(find.text('登录 JM 账号'), findsNothing);
    expect(find.byKey(const ValueKey('jm-profile-messages')), findsOneWidget);
    expect(find.text('我的内容'), findsOneWidget);
    expect(find.text('全部收藏'), findsOneWidget);
    expect(find.text('剧情收藏'), findsOneWidget);
    expect(api.requestedFavoriteFolders, ['0']);

    await tester.tap(find.byKey(const ValueKey('jm-favorite-folder-folder-2')));
    await tester.pumpAndSettle();
    expect(api.requestedFavoriteFolders, ['0', 'folder-2']);
    expect(find.text('还没有收藏漫画'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorite folder failure keeps the default library usable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const user = JmUser(
      uid: '9002',
      username: '收藏测试',
      email: '',
      photo: '',
      coin: 100,
      level: 3,
      levelName: 'Lv.3',
      exp: 20,
      nextLevelExp: 100,
      expPercent: 20,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmProfilePage(),
        apiOverride: _FolderErrorProfileApi(),
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('还没有收藏漫画'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-favorite-folder-0')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('jm-favorite-folder-manage')),
      findsOneWidget,
    );
    expect(find.text('内容没有加载出来'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorite folder switch surfaces a retryable error', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const user = JmUser(
      uid: '9003',
      username: '收藏切换',
      email: '',
      photo: '',
      coin: 100,
      level: 3,
      levelName: 'Lv.3',
      exp: 20,
      nextLevelExp: 100,
      expPercent: 20,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmProfilePage(),
        apiOverride: _FolderSwitchErrorProfileApi(),
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('jm-favorite-folder-folder-2')));
    await tester.pumpAndSettle();
    expect(find.text('内容没有加载出来'), findsOneWidget);
    expect(find.text('重新加载'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'profile favorite library loads the next page without duplicates',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = _PagedProfileApi();
      const user = JmUser(
        uid: '9010',
        username: '分页测试',
        email: '',
        photo: '',
        coin: 100,
        level: 3,
        levelName: 'Lv.3',
        exp: 20,
        nextLevelExp: 100,
        expPercent: 20,
        favorites: 2,
        favoriteLimit: 100,
        adFree: false,
        badges: [],
        session: 'session-test',
        token: 'token-test',
      );
      await tester.pumpWidget(
        await _buildTestApp(
          const JmProfilePage(),
          apiOverride: api,
          initialValues: {
            'jm_user': jsonEncode(user.toJson()),
            'jm_token': 'token-test',
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('分页漫画一'), findsOneWidget);
      expect(find.text('分页漫画二'), findsNothing);
      final scroll = find.byKey(
        const PageStorageKey<String>('jm-profile-scroll-v2-true'),
      );
      await tester.fling(scroll, const Offset(0, -1200), 1800);
      await tester.pumpAndSettle();

      expect(api.requestedPages, [1, 2]);
      expect(find.text('分页漫画一'), findsOneWidget);
      expect(find.text('分页漫画二'), findsOneWidget);
      expect(find.text('已经到底了'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('profile load-more failure can retry the same page', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedProfileApi(failPageTwo: true);
    const user = JmUser(
      uid: '9011',
      username: '分页失败',
      email: '',
      photo: '',
      coin: 100,
      level: 3,
      levelName: 'Lv.3',
      exp: 20,
      nextLevelExp: 100,
      expPercent: 20,
      favorites: 2,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmProfilePage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    final scroll = find.byKey(
      const PageStorageKey<String>('jm-profile-scroll-v2-true'),
    );
    await tester.fling(scroll, const Offset(0, -1200), 1800);
    await tester.pumpAndSettle();
    expect(find.text('加载失败，点此重试'), findsOneWidget);

    api.failPageTwo = false;
    await tester.tap(find.text('加载失败，点此重试'));
    await tester.pumpAndSettle();
    expect(api.requestedPages, [1, 2, 2]);
    expect(find.text('分页漫画二'), findsOneWidget);
    expect(find.text('已经到底了'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile watch list paginates independently from favorites', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _PagedProfileApi();
    const user = JmUser(
      uid: '9012',
      username: '追漫分页',
      email: '',
      photo: '',
      coin: 100,
      level: 3,
      levelName: 'Lv.3',
      exp: 20,
      nextLevelExp: 100,
      expPercent: 20,
      favorites: 2,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmProfilePage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('追漫'));
    await tester.pumpAndSettle();
    expect(find.text('分页漫画一'), findsOneWidget);
    final scroll = find.byKey(
      const PageStorageKey<String>('jm-profile-scroll-v2-true'),
    );
    await tester.fling(scroll, const Offset(0, -1200), 1800);
    await tester.pumpAndSettle();

    expect(api.requestedPages, [1]);
    expect(api.requestedWatchPages, [1, 2]);
    expect(find.text('分页漫画二'), findsOneWidget);
    expect(find.text('已经到底了'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('comic favorite folders can be created, renamed and deleted', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _ComicFolderApi();
    const user = JmUser(
      uid: '9020',
      username: '收藏夹测试',
      email: '',
      photo: '',
      coin: 100,
      level: 3,
      levelName: 'Lv.3',
      exp: 20,
      nextLevelExp: 100,
      expPercent: 20,
      favorites: 20,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmProfilePage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    final manage = find.byKey(const ValueKey('jm-favorite-folder-manage'));
    await tester.ensureVisible(manage);
    await tester.pumpAndSettle();
    await tester.tap(manage);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-comic-folder-manager')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('jm-comic-folder-add')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('jm-comic-folder-name-input')),
      '旅行收藏',
    );
    await tester.tap(
      find.byKey(const ValueKey('jm-comic-folder-name-confirm')),
    );
    await tester.pumpAndSettle();
    expect(api.edits.last['type'], 'add');
    expect(find.text('旅行收藏'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('jm-comic-folder-rename-folder-3')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('jm-comic-folder-name-input')),
      '旅行与日常',
    );
    await tester.tap(
      find.byKey(const ValueKey('jm-comic-folder-name-confirm')),
    );
    await tester.pumpAndSettle();
    expect(api.edits.last['type'], 'edit');
    expect(find.text('旅行与日常'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('jm-comic-folder-delete-folder-3')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('jm-comic-folder-delete-confirm')),
    );
    await tester.pumpAndSettle();
    expect(api.edits.last['type'], 'del');
    expect(find.text('旅行与日常'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('task center selects an unlocked title and updates the account', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _TasksApi();
    const user = JmUser(
      uid: 'task-user',
      username: '任务测试',
      email: '',
      photo: '',
      coin: 1000,
      level: 2,
      levelName: '呢喃的歌聲',
      exp: 10,
      nextLevelExp: 100,
      expPercent: 10,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmTasksPage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('称号、徽章与每日进度'), findsOneWidget);
    expect(api.requestedTaskQueries, contains('title:my'));
    expect(
      find.byKey(const ValueKey('jm-task-title-select-title-1')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('jm-task-title-select-title-2')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('jm-task-title-select-title-3')),
      findsNothing,
    );

    await tester.tap(
      find.byKey(const ValueKey('jm-task-title-select-title-2')),
    );
    await tester.pumpAndSettle();
    expect(find.text('切换当前称号？'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-task-title-confirm')));
    await tester.pumpAndSettle();

    expect(api.selectedTaskIds, ['title:title-2']);
    expect(
      find.byKey(const ValueKey('jm-task-title-select-title-2')),
      findsNothing,
    );
    expect(find.text('当前称号'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('badge tab confirms a purchase and refreshes owned badges', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _TasksApi();
    const user = JmUser(
      uid: 'task-user',
      username: '任务测试',
      email: '',
      photo: '',
      coin: 1000,
      level: 2,
      levelName: '呢喃的歌聲',
      exp: 10,
      nextLevelExp: 100,
      expPercent: 10,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmTasksPage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(JmSegmentedControl<String>),
        matching: find.text('徽章'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('没有可显示的徽章'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(JmSegmentedControl<String>),
        matching: find.text('全部'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('史萊姆王'), findsOneWidget);
    final buy = find.byKey(const ValueKey('jm-task-badge-buy-badge-1'));
    expect(buy, findsOneWidget);

    await tester.tap(buy);
    await tester.pumpAndSettle();
    expect(find.text('购买徽章？'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-task-badge-confirm')));
    await tester.pumpAndSettle();

    expect(api.purchasedTaskIds, ['badge-1']);
    expect(find.text('已拥有'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('jm-task-badge-buy-badge-1')),
      findsNothing,
    );
    expect(api.requestedTaskQueries, contains('badge:all'));
    expect(api.requestedTaskQueries, contains('badge:my'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('coin and exp progress stay read-only', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _TasksApi();
    const user = JmUser(
      uid: 'task-user',
      username: '任务测试',
      email: '',
      photo: '',
      coin: 1000,
      level: 2,
      levelName: '呢喃的歌聲',
      exp: 10,
      nextLevelExp: 100,
      expPercent: 10,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmTasksPage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(JmSegmentedControl<String>),
        matching: find.text('JCoin'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-task-progress-coin-1')),
      findsOneWidget,
    );
    expect(find.text('0 / 6'), findsOneWidget);
    expect(find.text('+5 JCoin'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-task-claim-coin-1')), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(JmSegmentedControl<String>),
        matching: find.text('EXP'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jm-task-progress-exp-1')),
      findsOneWidget,
    );
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text('已完成'), findsOneWidget);
    expect(find.text('+10 EXP'), findsOneWidget);
    expect(api.purchasedTaskIds, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('badge purchase failure keeps the purchase button', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _TasksApi()..failPurchase = true;
    const user = JmUser(
      uid: 'task-user',
      username: '任务测试',
      email: '',
      photo: '',
      coin: 1000,
      level: 2,
      levelName: '呢喃的歌聲',
      exp: 10,
      nextLevelExp: 100,
      expPercent: 10,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmTasksPage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(JmSegmentedControl<String>),
        matching: find.text('徽章'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(JmSegmentedControl<String>),
        matching: find.text('全部'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-task-badge-buy-badge-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-task-badge-confirm')));
    await tester.pumpAndSettle();

    expect(api.purchasedTaskIds, ['badge-1']);
    expect(find.text('徽章购买失败'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('jm-task-badge-buy-badge-1')),
      findsOneWidget,
    );
    expect(find.text('已拥有'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bonus draw confirms, updates coin and shows serial result', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _BonusApi();
    const user = JmUser(
      uid: 'bonus-user',
      username: '番赏测试',
      email: '',
      photo: '',
      coin: 1000,
      level: 2,
      levelName: 'Lv.2',
      exp: 10,
      nextLevelExp: 100,
      expPercent: 10,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const bonus_page.JmBonusPage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('测试一番赏'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('jm-bonus-draw-single')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-bonus-draw-single')));
    await tester.pumpAndSettle();
    expect(find.text('确认单抽？'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-bonus-draw-confirm')));
    await tester.pumpAndSettle();

    expect(api.drawRequests, ['bonus-1:1']);
    expect(find.byKey(const ValueKey('jm-bonus-draw-result')), findsOneWidget);
    expect(find.text('JM-ABC-123'), findsOneWidget);
    expect(find.text('账号余额 800 JCoin'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jm-bonus-result-close')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('bonus draw failure keeps draw controls available', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _BonusApi(failDraw: true);
    const user = JmUser(
      uid: 'bonus-user',
      username: '番赏测试',
      email: '',
      photo: '',
      coin: 1000,
      level: 2,
      levelName: 'Lv.2',
      exp: 10,
      nextLevelExp: 100,
      expPercent: 10,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const bonus_page.JmBonusPage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('测试一番赏'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-bonus-draw-single')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-bonus-draw-confirm')));
    await tester.pumpAndSettle();

    expect(api.drawRequests, ['bonus-1:1']);
    expect(find.text('抽取失败'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-bonus-draw-result')), findsNothing);
    expect(find.byKey(const ValueKey('jm-bonus-draw-single')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tag block switches save selected tags', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _TagBlockApi(level: 8);
    const user = JmUser(
      uid: 'tag-user',
      username: '标签测试',
      email: '',
      photo: '',
      coin: 0,
      level: 8,
      levelName: 'Lv.8',
      exp: 10,
      nextLevelExp: 100,
      expPercent: 10,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmTagBlockPage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const ValueKey('jm-tag-block-同人')))
          .value,
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('jm-tag-block-短篇')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-tag-block-save')));
    await tester.pumpAndSettle();

    expect(api.savedTags, [
      ['同人', '短篇'],
    ]);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const ValueKey('jm-tag-block-短篇')))
          .value,
      isTrue,
    );
    expect(find.text('设置成功'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tag block is locked below level eight', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _TagBlockApi(level: 3);
    const user = JmUser(
      uid: 'tag-user',
      username: '标签测试',
      email: '',
      photo: '',
      coin: 0,
      level: 3,
      levelName: 'Lv.3',
      exp: 10,
      nextLevelExp: 100,
      expPercent: 10,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmTagBlockPage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('等级 8 开放使用'), findsOneWidget);
    expect(find.byKey(const ValueKey('jm-tag-block-save')), findsNothing);
    final tile = tester.widget<SwitchListTile>(
      find.byKey(const ValueKey('jm-tag-block-同人')),
    );
    expect(tile.onChanged, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tag block save failure keeps the edited switches', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _TagBlockApi(level: 8, failSave: true);
    const user = JmUser(
      uid: 'tag-user',
      username: '标签测试',
      email: '',
      photo: '',
      coin: 0,
      level: 8,
      levelName: 'Lv.8',
      exp: 10,
      nextLevelExp: 100,
      expPercent: 10,
      favorites: 0,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmTagBlockPage(),
        apiOverride: api,
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('jm-tag-block-短篇')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-tag-block-save')));
    await tester.pumpAndSettle();

    expect(find.text('标签屏蔽保存失败'), findsOneWidget);
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const ValueKey('jm-tag-block-短篇')))
          .value,
      isTrue,
    );
    expect(find.byKey(const ValueKey('jm-tag-block-save')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('root shell keeps profile content visible above floating bar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      await _buildTestApp(
        const JmRootShell(initialIndex: 3, enableStartupChecks: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('我的内容'), findsOneWidget);
    expect(find.text('我的'), findsWidgets);
    expect(tester.getSize(find.byType(JmAppBottomBar)).height, lessThan(120));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'profile tab can navigate to other primary tabs and system back',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        await _buildTestApp(const JmRootShell(enableStartupChecks: false)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('jm-nav-item-1')));
      await tester.pumpAndSettle();
      expect(_tabVisible(tester, 1), isTrue);
      expect(_tabVisible(tester, 3), isFalse);

      await tester.tap(find.byKey(const ValueKey('jm-nav-item-3')));
      await tester.pumpAndSettle();
      expect(_tabVisible(tester, 3), isTrue);
      expect(_tabVisible(tester, 1), isFalse);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_tabVisible(tester, 1), isTrue);
      expect(_tabVisible(tester, 3), isFalse);

      await tester.tap(find.byKey(const ValueKey('jm-nav-item-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('jm-nav-item-3')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_tabVisible(tester, 0), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'tab switch immediately stops painting and hit-testing old page',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        await _buildTestApp(
          const JmRootShell(initialIndex: 3, enableStartupChecks: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(_tabVisible(tester, 3), isTrue);
      expect(_tabVisible(tester, 1), isFalse);

      await tester.tap(find.byKey(const ValueKey('jm-nav-item-1')));
      await tester.pump();
      expect(_tabVisible(tester, 3), isFalse);
      expect(_tabVisible(tester, 1), isTrue);
      expect(find.text('我的内容').hitTestable(), findsNothing);
      expect(find.text('正在整理分类').hitTestable(), findsOneWidget);

      await tester.pumpAndSettle();
      expect(_tabVisible(tester, 3), isFalse);
      expect(_tabVisible(tester, 1), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('rapid tab switches expose only the final page', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      await _buildTestApp(
        const JmRootShell(initialIndex: 3, enableStartupChecks: false),
      ),
    );
    await tester.pumpAndSettle();

    for (final index in [1, 2, 0, 3, 1, 2]) {
      await tester.tap(find.byKey(ValueKey('jm-nav-item-$index')));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump();

    for (final index in [0, 1, 3]) {
      expect(_tabVisible(tester, index), isFalse);
    }
    expect(_tabVisible(tester, 2), isTrue);

    await tester.pumpAndSettle();
    expect(_tabVisible(tester, 2), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile scroll position survives switching tabs', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      await _buildTestApp(
        const JmRootShell(initialIndex: 3, enableStartupChecks: false),
      ),
    );
    await tester.pumpAndSettle();

    final profileList = find.byKey(
      const PageStorageKey<String>('jm-profile-scroll-v2-false'),
    );
    await tester.drag(profileList, const Offset(0, -260));
    await tester.pumpAndSettle();
    final before = tester
        .state<ScrollableState>(
          find.descendant(of: profileList, matching: find.byType(Scrollable)),
        )
        .position
        .pixels;
    expect(before, greaterThan(0));

    await tester.tap(find.byKey(const ValueKey('jm-nav-item-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jm-nav-item-3')));
    await tester.pumpAndSettle();

    final after = tester
        .state<ScrollableState>(
          find.descendant(of: profileList, matching: find.byType(Scrollable)),
        )
        .position
        .pixels;
    expect(after, closeTo(before, 0.1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'desktop command palette filters and runs a command by keyboard',
    (tester) async {
      _useDesktopTestView(tester);
      await tester.pumpWidget(
        await _buildTestApp(
          const JmRootShell(initialIndex: 3, enableStartupChecks: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('jm-desktop-command')), findsOneWidget);
      await _sendControlShortcut(tester, LogicalKeyboardKey.keyK);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('jm-command-palette')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('jm-command-search')),
        '设置',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('jm-command-settings')), findsOneWidget);
      expect(find.byKey(const ValueKey('jm-command-tab-home')), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text('外观与语言'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('desktop navigation announces one actionable destination', (
    tester,
  ) async {
    _useDesktopTestView(tester);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        await _buildTestApp(
          const JmRootShell(initialIndex: 3, enableStartupChecks: false),
        ),
      );
      await tester.pumpAndSettle();
      final owner = tester.binding.renderViews.single.owner!.semanticsOwner!;
      final labeled = <SemanticsNode>[];
      void collect(SemanticsNode node) {
        if (node.label == '分类') labeled.add(node);
        node.visitChildren((child) {
          collect(child);
          return true;
        });
      }

      collect(owner.rootSemanticsNode!);
      expect(labeled, hasLength(1));
      expect(
        labeled.single.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );
      owner.performAction(labeled.single.id, SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(_tabVisible(tester, 1), isTrue);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('desktop command palette exposes the creator library', (
    tester,
  ) async {
    _useDesktopTestView(tester);
    await tester.pumpWidget(
      await _buildTestApp(
        const JmRootShell(initialIndex: 3, enableStartupChecks: false),
      ),
    );
    await tester.pumpAndSettle();

    await _sendControlShortcut(tester, LogicalKeyboardKey.keyK);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('jm-command-search')),
      '创作',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('jm-command-creators')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('control number shortcuts switch all four primary tabs', (
    tester,
  ) async {
    _useDesktopTestView(tester);
    await tester.pumpWidget(
      await _buildTestApp(
        const JmRootShell(initialIndex: 3, enableStartupChecks: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(_tabVisible(tester, 3), isTrue);
    await _sendControlShortcut(tester, LogicalKeyboardKey.digit1);
    expect(_tabVisible(tester, 0), isTrue);
    await _sendControlShortcut(tester, LogicalKeyboardKey.digit2);
    expect(_tabVisible(tester, 1), isTrue);
    await _sendControlShortcut(tester, LogicalKeyboardKey.digit3);
    expect(_tabVisible(tester, 2), isTrue);
    await _sendControlShortcut(tester, LogicalKeyboardKey.digit4);
    expect(_tabVisible(tester, 3), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('question mark opens the desktop shortcut guide', (tester) async {
    _useDesktopTestView(tester);
    await tester.pumpWidget(
      await _buildTestApp(
        const JmRootShell(initialIndex: 3, enableStartupChecks: false),
      ),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();

    expect(find.text('桌面快捷键'), findsOneWidget);
    expect(find.text('打开命令面板'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile page adapts to desktop width', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(await _buildTestApp(const JmProfilePage()));
    await tester.pumpAndSettle();

    expect(find.text('账号、内容库与阅读服务'), findsNothing);
    expect(find.text('登录后同步收藏和阅读进度'), findsOneWidget);
    expect(find.text('我的内容'), findsOneWidget);
    expect(find.text('常用服务'), findsOneWidget);
    expect(find.text('发现更多'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorite folder strip fits the desktop profile layout', (
    tester,
  ) async {
    _useDesktopTestView(tester);
    const user = JmUser(
      uid: '9004',
      username: '桌面收藏',
      email: '',
      photo: '',
      coin: 100,
      level: 3,
      levelName: 'Lv.3',
      exp: 20,
      nextLevelExp: 100,
      expPercent: 20,
      favorites: 20,
      favoriteLimit: 100,
      adFree: false,
      badges: [],
      session: 'session-test',
      token: 'token-test',
    );
    await tester.pumpWidget(
      await _buildTestApp(
        const JmProfilePage(),
        apiOverride: _LoggedProfileApi(),
        initialValues: {
          'jm_user': jsonEncode(user.toJson()),
          'jm_token': 'token-test',
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('我的内容'), findsOneWidget);
    expect(find.text('剧情收藏'), findsOneWidget);
    expect(find.text('画风收藏'), findsOneWidget);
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
