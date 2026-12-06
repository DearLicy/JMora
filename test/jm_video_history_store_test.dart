import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/services/jm_video_history_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  JmVideoHistoryEntry entry(
    String id, {
    int minutes = 2,
    int seconds = 30,
    int updatedAt = 1,
  }) {
    return JmVideoHistoryEntry(
      contentId: id,
      title: '影片 $id',
      poster: 'https://example.com/$id.jpg',
      videoType: 'movie',
      position: const Duration(seconds: 30),
      duration: Duration(minutes: minutes, seconds: seconds),
      updatedAt: updatedAt,
    );
  }

  test('video history saves, sorts and deduplicates entries', () async {
    const store = JmVideoHistoryStore();
    await store.save(entry('a', updatedAt: 1));
    await store.save(entry('b', updatedAt: 2));
    await store.save(entry('a', updatedAt: 3));

    final history = await store.readAll();
    expect(history.map((item) => item.contentId), ['a', 'b']);
    expect(history.first.updatedAt, 3);
  });

  test('video history caps retained entries', () async {
    const store = JmVideoHistoryStore();
    for (var index = 0; index < JmVideoHistoryStore.maxEntries + 5; index++) {
      await store.save(entry('video-$index', updatedAt: index));
    }

    final history = await store.readAll();
    expect(history, hasLength(JmVideoHistoryStore.maxEntries));
    expect(history.first.contentId, 'video-34');
    expect(history.last.contentId, 'video-5');
  });

  test('video history removes completed, short and deleted entries', () async {
    const store = JmVideoHistoryStore();
    await store.save(entry('keep'));
    await store.save(entry('remove'));
    await store.remove('remove');
    await store.save(entry('near-end', minutes: 0, seconds: 35));
    await store.save(
      JmVideoHistoryEntry(
        contentId: 'short',
        title: '短片',
        poster: '',
        videoType: 'video',
        position: const Duration(seconds: 3),
        duration: const Duration(minutes: 2),
        updatedAt: 2,
      ),
    );

    final history = await store.readAll();
    expect(history.map((item) => item.contentId), ['keep']);
    await store.clear();
    expect(await store.readAll(), isEmpty);
  });
}
