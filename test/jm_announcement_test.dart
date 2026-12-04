import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/models/jm_announcement.dart';

void main() {
  test('announcement feed parses and filters active entries', () {
    final feed = JmAnnouncementFeed.fromJsonString('''
{
  "schema_version": 1,
  "updated_at": "2026-12-04T14:30:00.000Z",
  "announcements": [{
    "id": "welcome-jmora",
    "type": "notice",
    "priority": "important",
    "title": "欢迎使用 JMora",
    "body": "远程公告测试",
    "published_at": "2026-12-04T14:30:00.000Z",
    "expires_at": null,
    "action": {"label": "查看项目", "url": "https://github.com/DearLicy/JMora"}
  }]
}
''');

    expect(feed.announcements, hasLength(1));
    expect(feed.announcements.first.type, JmAnnouncementType.notice);
    expect(feed.announcements.first.isImportant, isTrue);
    expect(
      feed.announcements.first.isActiveAt(DateTime.utc(2026, 12, 5)),
      isTrue,
    );
    expect(feed.toJsonString(), contains('welcome-jmora'));
  });

  test('announcement rejects invalid action URL', () {
    expect(
      () => JmAnnouncementFeed.fromJsonString('''
{
  "schema_version": 1,
  "updated_at": "2026-12-04T14:30:00.000Z",
  "announcements": [{
    "id": "bad-action",
    "type": "notice",
    "priority": "normal",
    "title": "标题",
    "body": "正文",
    "published_at": "2026-12-04T14:30:00.000Z",
    "action": {"label": "打开", "url": "http://example.com"}
  }]
}
'''),
      throwsFormatException,
    );
  });
}
