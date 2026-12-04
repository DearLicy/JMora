import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/models/jm_models.dart';

void main() {
  test('comic summary builds cover and parses category', () {
    final comic = JmComicSummary.fromJson({
      'id': '1495494',
      'name': 'Example',
      'author': 'Author',
      'category': {'title': '同人'},
      'category_sub': {'title': '短篇'},
      'update_at': 1796353922,
      'is_favorite': true,
    }, imageHost: 'https://img.example');

    expect(comic.coverUrl, 'https://img.example/media/albums/1495494.jpg');
    expect(comic.category, '同人');
    expect(comic.subCategory, '短篇');
    expect(comic.isFavorite, isTrue);
  });

  test('detail parses chapters and related list', () {
    final detail = JmComicDetail.fromJson({
      'id': 123,
      'name': 'Serial',
      'author': ['A', 'B'],
      'tags': 'Tag1 Tag2',
      'series': [
        {'id': '124', 'name': '第1话', 'sort': '1'},
      ],
      'related_list': [
        {'id': '125', 'name': 'Related'},
      ],
      'series_id': '123',
      'total_photos': '20',
      'total_views': '88',
      'likes': '9',
      'comment_total': '3',
    }, imageHost: 'https://img.example');

    expect(detail.authors, ['A', 'B']);
    expect(detail.tags, ['Tag1', 'Tag2']);
    expect(detail.series.single.id, '124');
    expect(detail.related.single.id, '125');
    expect(detail.totalPhotos, 20);
    expect(detail.firstReadId, '124');
  });

  test('favorite result understands remove', () {
    final result = JmFavoriteResult.fromJson({
      'status': 'ok',
      'type': 'remove',
      'msg': '已取消收藏',
    });

    expect(result.success, isTrue);
    expect(result.isFavorite, isFalse);
    expect(result.message, '已取消收藏');
  });

  test('daily record flattens grouped cells', () {
    final daily = JmDailyData.fromJson({
      'daily_id': 75,
      'event_name': 'December',
      'record': [
        [
          {'date': '01', 'signed': true, 'bonus': false},
          {'date': '02', 'signed': false, 'bonus': true},
        ],
      ],
      'makeup_used': 2,
      'makeup_limit': 5,
      'makeup_available': true,
    });

    expect(daily.dailyId, '75');
    expect(daily.record.length, 2);
    expect(daily.record.last.bonus, isTrue);
    expect(daily.makeupLimit, 5);
  });

  test('reading position round-trips through json', () {
    const position = JmReadingPosition(
      albumId: '123',
      readId: '124',
      chapterTitle: '第1话',
      albumTitle: '测试漫画',
      coverUrl: 'https://img.example/123.jpg',
      page: 7,
      updatedAt: 1700000000,
    );
    final restored = JmReadingPosition.fromJson(position.toJson());

    expect(restored.albumId, '123');
    expect(restored.readId, '124');
    expect(restored.albumTitle, '测试漫画');
    expect(restored.coverUrl, 'https://img.example/123.jpg');
    expect(restored.page, 7);
  });

  test('notification strips markup and entities', () {
    const notification = JmNotificationItem(
      id: '1',
      type: 'site_notice',
      title: 'Notice',
      content: '<p>Hello&nbsp;world &amp; all</p><br/>Bye',
      date: '2026-12-04',
      read: false,
    );

    expect(notification.plainContent, contains('Hello world & all'));
    expect(notification.plainContent, isNot(contains('<p>')));
  });
}
