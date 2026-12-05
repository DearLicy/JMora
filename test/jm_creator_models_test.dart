import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/models/jm_creator_models.dart';

void main() {
  test('creator author page unwraps nested APP data', () {
    final page = JmCreatorAuthorPage.fromJson({
      'status': '200',
      'data': {
        'total': '20931',
        'content': [
          {
            'id': '7118',
            'author_name': 'SirensParadise',
            'update_date': '248 天 前',
            'author_avatar': '/media/library/artists/7118/icon/18446886.gif',
            'background_image':
                '/media/library/artists/7118/banner/18446886.gif',
          },
        ],
      },
    }, imageHost: 'https://img.example.test');

    expect(page.total, 20931);
    expect(page.items, hasLength(1));
    expect(page.items.single.id, '7118');
    expect(page.items.single.name, 'SirensParadise');
    expect(
      page.items.single.avatar,
      'https://img.example.test/media/library/artists/7118/icon/18446886.gif',
    );
    expect(page.items.single.hasBackground, isTrue);
  });

  test('creator work page parses filters and numeric strings', () {
    final page = JmCreatorWorkListPage.fromJson({
      'status': 200,
      'data': {
        'total': 2785723,
        'content': [
          {
            'id': '1100557',
            'work_image': '/media/library/album/1100557/thumb/album.jpg',
            'work_title': 'Room Service - Alpha 0.1',
            'work_date': '2026-04-01 16:14:49',
            'platform_name': 'patreon',
            'author_name': 'SirensParadise',
            'author_id': '7118',
          },
        ],
        'filters': {
          'source': [
            {'service': 'boosty', 'name': 'Boosty'},
            {'service': 'patreon', 'name': 'Patreon'},
          ],
          'language': [
            '原文',
            {'value': 'zh', 'label': '中文'},
          ],
        },
      },
    }, imageHost: 'https://img.example.test');

    expect(page.total, 2785723);
    expect(page.items.single.title, 'Room Service - Alpha 0.1');
    expect(page.items.single.platformName, 'patreon');
    expect(page.items.single.authorId, '7118');
    expect(page.filters.languages, ['原文', '中文']);
    expect(page.filters.sources.map((item) => item.value), [
      'boosty',
      'patreon',
    ]);
    expect(page.filters.sources.first.label, 'Boosty');
  });

  test('creator profile parses sponsor links and related works', () {
    final profile = JmCreatorProfile.fromJson({
      'data': {
        'id': '7118',
        'author_name': 'SirensParadise',
        'work_title': 'Latest work',
        'work_date': '2026-04-01',
        'author_avatar': '/avatar.gif',
        'background_image': '/banner.gif',
        'sponsor': [
          {
            'name': 'Patreon',
            'url': 'https://patreon.example.test/sirens',
            'icon': '/icons/patreon.png',
          },
        ],
        'related_works': [
          {
            'id': 'work-1',
            'work_title': 'Related work',
            'work_image': '/works/1.jpg',
            'author_id': '7118',
          },
        ],
        'filters': {
          'language': ['原文'],
          'source': [
            {'service': 'patreon', 'name': 'Patreon'},
          ],
        },
      },
    }, imageHost: 'https://img.example.test');

    expect(profile.authorName, 'SirensParadise');
    expect(profile.avatar, 'https://img.example.test/avatar.gif');
    expect(profile.sponsors.single.canOpen, isTrue);
    expect(
      profile.sponsors.single.image,
      'https://img.example.test/icons/patreon.png',
    );
    expect(profile.relatedWorks.single.id, 'work-1');
    expect(profile.filters.languages, ['原文']);
  });

  test('creator work info unwraps nested info', () {
    final info = JmCreatorWorkInfo.fromJson({
      'code': '200',
      'data': {
        'data': {
          'id': '1100557',
          'work_title': 'Room Service',
          'work_date': '2026-04-01',
          'author_name': 'SirensParadise',
          'related_works': [
            {'id': '1100558', 'work_title': 'Next work'},
          ],
        },
      },
    }, imageHost: 'https://img.example.test');

    expect(info.id, '1100557');
    expect(info.title, 'Room Service');
    expect(info.relatedWorks.single.id, '1100558');
  });

  test('creator work detail sorts images and keeps HTML content', () {
    final detail = JmCreatorWorkDetail.fromJson({
      'id': '1100557',
      'name': 'Room Service',
      'total_page': 2,
      'content': '<p>公开版<br>更新说明</p>',
      'images': [
        {'image': '/images/2.jpg', 'page': 2},
        {'image': '/images/1.jpg', 'page': 1},
      ],
      'adddt': '2026-04-01',
      'author_name': 'SirensParadise',
    }, imageHost: 'https://img.example.test');

    expect(detail.images.map((item) => item.page), [1, 2]);
    expect(detail.images.first.url, 'https://img.example.test/images/1.jpg');
    expect(detail.plainContent, '公开版\n更新说明');
    expect(detail.workDate, '2026-04-01');
  });

  test('creator pages tolerate empty filters and missing list fields', () {
    final works = JmCreatorWorkListPage.fromJson({
      'data': {
        'status': 200,
        'data': {'total': '0', 'content': <dynamic>[], 'filters': null},
      },
    }, imageHost: '');
    final authors = JmCreatorAuthorPage.fromJson({
      'total': '0',
      'content': <dynamic>[],
    });
    final detail = JmCreatorWorkDetail.fromJson({'id': 'empty'});

    expect(works.items, isEmpty);
    expect(works.filters.isEmpty, isTrue);
    expect(authors.items, isEmpty);
    expect(detail.images, isEmpty);
    expect(detail.totalPage, 0);
  });
}
