import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/services/jm_video_progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('video progress saves and restores valid position', () async {
    const store = JmVideoProgressStore();
    await store.save(
      'video-1',
      const Duration(seconds: 42),
      const Duration(minutes: 2),
    );
    expect(await store.read('video-1'), const Duration(seconds: 42));
  });

  test('video progress clears near the end and for short positions', () async {
    const store = JmVideoProgressStore();
    await store.save(
      'video-1',
      const Duration(seconds: 42),
      const Duration(minutes: 2),
    );
    await store.save(
      'video-1',
      const Duration(seconds: 115),
      const Duration(minutes: 2),
    );
    expect(await store.read('video-1'), isNull);

    await store.save(
      'video-2',
      const Duration(seconds: 3),
      const Duration(minutes: 2),
    );
    expect(await store.read('video-2'), isNull);
  });

  test('video progress ignores empty content ids', () async {
    const store = JmVideoProgressStore();
    await store.save(
      ' ',
      const Duration(seconds: 30),
      const Duration(minutes: 2),
    );
    expect(await store.read(' '), isNull);
    await store.clear(' ');
  });
}
