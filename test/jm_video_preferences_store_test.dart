import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/services/jm_video_preferences_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('video preferences default to normal speed and sound enabled', () async {
    const store = JmVideoPreferencesStore();
    final preferences = await store.read();
    expect(preferences.speed, 1);
    expect(preferences.muted, isFalse);
  });

  test('video preferences persist speed and mute', () async {
    const store = JmVideoPreferencesStore();
    await store.setSpeed(1.5);
    await store.setMuted(true);

    final preferences = await store.read();
    expect(preferences.speed, 1.5);
    expect(preferences.muted, isTrue);
  });

  test('unsupported speed is normalized to normal playback', () async {
    SharedPreferences.setMockInitialValues({
      JmVideoPreferencesStore.speedKey: 1.7,
    });
    const store = JmVideoPreferencesStore();
    expect((await store.read()).speed, 1);

    await store.setSpeed(1.7);
    final shared = await SharedPreferences.getInstance();
    expect(shared.getDouble(JmVideoPreferencesStore.speedKey), 1);
  });
}
