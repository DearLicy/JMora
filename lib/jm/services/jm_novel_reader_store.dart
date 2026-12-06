import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum JmNovelReaderTheme { light, sepia, dark }

class JmNovelReaderSettings {
  const JmNovelReaderSettings({
    this.fontSize = 18,
    this.lineHeight = 1.9,
    this.paragraphSpacing = 18,
    this.theme = JmNovelReaderTheme.sepia,
  });

  final double fontSize;
  final double lineHeight;
  final double paragraphSpacing;
  final JmNovelReaderTheme theme;

  JmNovelReaderSettings copyWith({
    double? fontSize,
    double? lineHeight,
    double? paragraphSpacing,
    JmNovelReaderTheme? theme,
  }) {
    return JmNovelReaderSettings(
      fontSize: (fontSize ?? this.fontSize).clamp(14, 28).toDouble(),
      lineHeight: (lineHeight ?? this.lineHeight).clamp(1.4, 2.4).toDouble(),
      paragraphSpacing: (paragraphSpacing ?? this.paragraphSpacing)
          .clamp(0, 40)
          .toDouble(),
      theme: theme ?? this.theme,
    );
  }

  Map<String, dynamic> toJson() => {
    'fontSize': fontSize,
    'lineHeight': lineHeight,
    'paragraphSpacing': paragraphSpacing,
    'theme': theme.name,
  };

  factory JmNovelReaderSettings.fromJson(Map<String, dynamic> json) {
    return JmNovelReaderSettings(
      fontSize: _doubleValue(json['fontSize'], 18).clamp(14, 28).toDouble(),
      lineHeight: _doubleValue(
        json['lineHeight'],
        1.9,
      ).clamp(1.4, 2.4).toDouble(),
      paragraphSpacing: _doubleValue(
        json['paragraphSpacing'],
        18,
      ).clamp(0, 40).toDouble(),
      theme: switch (json['theme']) {
        'light' => JmNovelReaderTheme.light,
        'dark' => JmNovelReaderTheme.dark,
        _ => JmNovelReaderTheme.sepia,
      },
    );
  }
}

class JmNovelReaderProgress {
  const JmNovelReaderProgress({
    required this.novelId,
    required this.chapterId,
    required this.chapterIndex,
    required this.scrollFraction,
    required this.updatedAt,
  });

  final String novelId;
  final String chapterId;
  final int chapterIndex;
  final double scrollFraction;
  final int updatedAt;

  Map<String, dynamic> toJson() => {
    'novelId': novelId,
    'chapterId': chapterId,
    'chapterIndex': chapterIndex,
    'scrollFraction': scrollFraction,
    'updatedAt': updatedAt,
  };

  factory JmNovelReaderProgress.fromJson(Map<String, dynamic> json) {
    return JmNovelReaderProgress(
      novelId: (json['novelId'] ?? '').toString().trim(),
      chapterId: (json['chapterId'] ?? '').toString().trim(),
      chapterIndex: _intValue(json['chapterIndex'], 0),
      scrollFraction: _doubleValue(
        json['scrollFraction'],
        0,
      ).clamp(0, 1).toDouble(),
      updatedAt: _intValue(json['updatedAt'], 0),
    );
  }
}

class JmNovelReaderStore {
  const JmNovelReaderStore();

  static const _progressPrefix = 'jmora.novel_reader_progress.v1.';
  static const _settingsKey = 'jmora.novel_reader_settings.v1';

  String _progressKey(String novelId) =>
      '$_progressPrefix${Uri.encodeComponent(novelId.trim())}';

  Future<JmNovelReaderProgress?> readProgress(String novelId) async {
    final id = novelId.trim();
    if (id.isEmpty) return null;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_progressKey(id));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final progress = JmNovelReaderProgress.fromJson(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
      if (progress.novelId != id ||
          progress.chapterId.isEmpty ||
          progress.scrollFraction < 0) {
        await preferences.remove(_progressKey(id));
        return null;
      }
      return progress;
    } catch (_) {
      await preferences.remove(_progressKey(id));
      return null;
    }
  }

  Future<void> saveProgress(JmNovelReaderProgress progress) async {
    final novelId = progress.novelId.trim();
    final chapterId = progress.chapterId.trim();
    if (novelId.isEmpty || chapterId.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _progressKey(novelId),
      jsonEncode(
        JmNovelReaderProgress(
          novelId: novelId,
          chapterId: chapterId,
          chapterIndex: progress.chapterIndex < 0 ? 0 : progress.chapterIndex,
          scrollFraction: progress.scrollFraction.clamp(0, 1).toDouble(),
          updatedAt: progress.updatedAt,
        ).toJson(),
      ),
    );
  }

  Future<void> clearProgress(String novelId) async {
    final id = novelId.trim();
    if (id.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_progressKey(id));
  }

  Future<JmNovelReaderSettings?> readSettings() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return JmNovelReaderSettings.fromJson(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
    } catch (_) {
      await preferences.remove(_settingsKey);
      return null;
    }
  }

  Future<void> saveSettings(JmNovelReaderSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_settingsKey, jsonEncode(settings.toJson()));
  }
}

double _doubleValue(dynamic value, double fallback) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

int _intValue(dynamic value, int fallback) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
