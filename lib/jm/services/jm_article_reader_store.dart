import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum JmArticleTheme { light, sepia, dark }

class JmArticleReaderSettings {
  const JmArticleReaderSettings({
    this.fontSize = 16,
    this.lineHeight = 1.85,
    this.theme = JmArticleTheme.sepia,
  });

  final double fontSize;
  final double lineHeight;
  final JmArticleTheme theme;

  JmArticleReaderSettings copyWith({
    double? fontSize,
    double? lineHeight,
    JmArticleTheme? theme,
  }) {
    return JmArticleReaderSettings(
      fontSize: (fontSize ?? this.fontSize).clamp(14, 26).toDouble(),
      lineHeight: (lineHeight ?? this.lineHeight).clamp(1.5, 2.3).toDouble(),
      theme: theme ?? this.theme,
    );
  }

  Map<String, dynamic> toJson() => {
    'fontSize': fontSize,
    'lineHeight': lineHeight,
    'theme': theme.name,
  };

  factory JmArticleReaderSettings.fromJson(Map<String, dynamic> json) {
    return JmArticleReaderSettings(
      fontSize: _doubleValue(json['fontSize'], 16).clamp(14, 26).toDouble(),
      lineHeight: _doubleValue(
        json['lineHeight'],
        1.85,
      ).clamp(1.5, 2.3).toDouble(),
      theme: switch (json['theme']) {
        'light' => JmArticleTheme.light,
        'dark' => JmArticleTheme.dark,
        _ => JmArticleTheme.sepia,
      },
    );
  }
}

class JmArticleReaderProgress {
  const JmArticleReaderProgress({
    required this.blogId,
    required this.scrollFraction,
    required this.updatedAt,
  });

  final String blogId;
  final double scrollFraction;
  final int updatedAt;

  Map<String, dynamic> toJson() => {
    'blogId': blogId,
    'scrollFraction': scrollFraction,
    'updatedAt': updatedAt,
  };

  factory JmArticleReaderProgress.fromJson(Map<String, dynamic> json) {
    return JmArticleReaderProgress(
      blogId: (json['blogId'] ?? '').toString().trim(),
      scrollFraction: _doubleValue(
        json['scrollFraction'],
        0,
      ).clamp(0, 1).toDouble(),
      updatedAt: _intValue(json['updatedAt'], 0),
    );
  }
}

class JmArticleReaderStore {
  const JmArticleReaderStore();

  static const _progressPrefix = 'jmora.article_reader_progress.v1.';
  static const _settingsKey = 'jmora.article_reader_settings.v1';

  String _progressKey(String blogId) =>
      '$_progressPrefix${Uri.encodeComponent(blogId.trim())}';

  Future<JmArticleReaderProgress?> readProgress(String blogId) async {
    final id = blogId.trim();
    if (id.isEmpty) return null;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_progressKey(id));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final progress = JmArticleReaderProgress.fromJson(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
      if (progress.blogId != id) {
        await preferences.remove(_progressKey(id));
        return null;
      }
      return progress;
    } catch (_) {
      await preferences.remove(_progressKey(id));
      return null;
    }
  }

  Future<void> saveProgress(JmArticleReaderProgress progress) async {
    final blogId = progress.blogId.trim();
    if (blogId.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _progressKey(blogId),
      jsonEncode(
        JmArticleReaderProgress(
          blogId: blogId,
          scrollFraction: progress.scrollFraction.clamp(0, 1).toDouble(),
          updatedAt: progress.updatedAt,
        ).toJson(),
      ),
    );
  }

  Future<void> clearProgress(String blogId) async {
    final id = blogId.trim();
    if (id.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_progressKey(id));
  }

  Future<JmArticleReaderSettings?> readSettings() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return JmArticleReaderSettings.fromJson(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
    } catch (_) {
      await preferences.remove(_settingsKey);
      return null;
    }
  }

  Future<void> saveSettings(JmArticleReaderSettings settings) async {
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
