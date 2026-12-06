import 'package:shared_preferences/shared_preferences.dart';

class JmVideoProgressStore {
  const JmVideoProgressStore();

  static const _prefix = 'jm_video_progress_';
  static const _minPosition = Duration(seconds: 5);
  static const _endGuard = Duration(seconds: 8);

  String _key(String contentId) => '$_prefix$contentId';

  Future<Duration?> read(String contentId) async {
    final id = contentId.trim();
    if (id.isEmpty) return null;
    final preferences = await SharedPreferences.getInstance();
    final millis = preferences.getInt(_key(id));
    if (millis == null || millis < _minPosition.inMilliseconds) return null;
    return Duration(milliseconds: millis);
  }

  Future<void> save(
    String contentId,
    Duration position,
    Duration duration,
  ) async {
    final id = contentId.trim();
    if (id.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    final total = duration.inMilliseconds;
    final current = position.inMilliseconds;
    if (total <= 0 ||
        current < _minPosition.inMilliseconds ||
        total - current <= _endGuard.inMilliseconds) {
      await preferences.remove(_key(id));
      return;
    }
    await preferences.setInt(_key(id), current);
  }

  Future<void> clear(String contentId) async {
    final id = contentId.trim();
    if (id.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_key(id));
  }
}
