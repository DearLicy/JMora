import 'package:shared_preferences/shared_preferences.dart';

class JmVideoPreferences {
  const JmVideoPreferences({this.speed = 1, this.muted = false});

  final double speed;
  final bool muted;
}

class JmVideoPreferencesStore {
  const JmVideoPreferencesStore();

  static const speedKey = 'jm_video_playback_speed_v1';
  static const mutedKey = 'jm_video_playback_muted_v1';
  static const supportedSpeeds = <double>[0.75, 1, 1.25, 1.5, 2];

  Future<JmVideoPreferences> read() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final storedSpeed = preferences.getDouble(speedKey) ?? 1;
      final speed = supportedSpeeds.contains(storedSpeed) ? storedSpeed : 1.0;
      return JmVideoPreferences(
        speed: speed,
        muted: preferences.getBool(mutedKey) ?? false,
      );
    } catch (_) {
      return const JmVideoPreferences();
    }
  }

  Future<void> setSpeed(double speed) async {
    final normalized = supportedSpeeds.contains(speed) ? speed : 1.0;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble(speedKey, normalized);
  }

  Future<void> setMuted(bool muted) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(mutedKey, muted);
  }
}
