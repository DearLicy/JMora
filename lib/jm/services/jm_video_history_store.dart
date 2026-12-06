import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class JmVideoHistoryEntry {
  const JmVideoHistoryEntry({
    required this.contentId,
    required this.title,
    required this.poster,
    required this.videoType,
    required this.position,
    required this.duration,
    required this.updatedAt,
  });

  final String contentId;
  final String title;
  final String poster;
  final String videoType;
  final Duration position;
  final Duration duration;
  final int updatedAt;

  bool get resumable =>
      contentId.isNotEmpty &&
      title.isNotEmpty &&
      position >= const Duration(seconds: 5) &&
      duration > Duration.zero &&
      duration - position > const Duration(seconds: 8);

  double get progress {
    final total = duration.inMilliseconds;
    if (total <= 0) return 0;
    return (position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  factory JmVideoHistoryEntry.fromJson(Map<String, dynamic> json) {
    return JmVideoHistoryEntry(
      contentId: _text(json['contentId']).trim(),
      title: _text(json['title']).trim(),
      poster: _text(json['poster']).trim(),
      videoType: _text(json['videoType'], 'movie'),
      position: Duration(milliseconds: _integer(json['positionMs'])),
      duration: Duration(milliseconds: _integer(json['durationMs'])),
      updatedAt: _integer(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'contentId': contentId,
    'title': title,
    'poster': poster,
    'videoType': videoType,
    'positionMs': position.inMilliseconds,
    'durationMs': duration.inMilliseconds,
    'updatedAt': updatedAt,
  };

  static String _text(Object? value, [String fallback = '']) {
    if (value == null) return fallback;
    return value.toString();
  }

  static int _integer(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? ''}') ?? 0;
  }
}

class JmVideoHistoryStore {
  const JmVideoHistoryStore();

  static const storageKey = 'jm_video_history_v1';
  static const maxEntries = 30;

  Future<List<JmVideoHistoryEntry>> readAll() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(storageKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final entries = decoded
          .whereType<Map>()
          .map(
            (item) => JmVideoHistoryEntry.fromJson(
              item.map((key, value) => MapEntry('$key', value)),
            ),
          )
          .where((entry) => entry.resumable)
          .toList(growable: false);
      entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return entries.take(maxEntries).toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(JmVideoHistoryEntry entry) async {
    if (!entry.resumable) {
      await remove(entry.contentId);
      return;
    }
    final current = await readAll();
    final next = [
      entry,
      ...current.where((item) => item.contentId != entry.contentId),
    ].take(maxEntries).toList(growable: false);
    await _write(next);
  }

  Future<void> remove(String contentId) async {
    final id = contentId.trim();
    if (id.isEmpty) return;
    final current = await readAll();
    await _write(current.where((entry) => entry.contentId != id).toList());
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(storageKey);
  }

  Future<void> _write(List<JmVideoHistoryEntry> entries) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      storageKey,
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
  }
}
