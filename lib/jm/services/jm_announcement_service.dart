import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/jm_announcement.dart';

typedef JmAnnouncementFetcher = Future<String?> Function(String url);

class JmAnnouncementController extends ChangeNotifier {
  JmAnnouncementController(this._prefs, {JmAnnouncementFetcher? fetcher})
    : _fetcher = fetcher ?? fetchRemoteText {
    _restoreLocalState();
  }

  static const cacheKey = 'jmora.announcements.cache.v1';
  static const lastCheckedKey = 'jmora.announcements.last_checked.v1';
  static const acknowledgedKey = 'jmora.announcements.acknowledged.v1';
  static const snoozedKey = 'jmora.announcements.snoozed.v1';
  static const foregroundRefreshInterval = Duration(minutes: 30);

  static const _announcementUrl = String.fromEnvironment(
    'JM_ANNOUNCEMENT_URL',
    defaultValue:
        'https://api.github.com/repos/DearLicy/JMora/contents/assets/data/announcements.json?ref=main',
  );
  static const _remoteUrls = [
    _announcementUrl,
    'https://cdn.jsdelivr.net/gh/DearLicy/JMora@main/assets/data/announcements.json',
    'https://raw.githubusercontent.com/DearLicy/JMora/main/assets/data/announcements.json',
  ];

  final SharedPreferences _prefs;
  final JmAnnouncementFetcher _fetcher;
  final Set<String> _acknowledged = {};
  final Map<String, DateTime> _snoozedUntil = {};
  JmAnnouncementFeed _feed = JmAnnouncementFeed.empty();
  DateTime? _lastCheckedAt;
  String? _lastError;
  bool _isRefreshing = false;
  bool _loaded = false;
  Future<void>? _bootstrapFuture;
  Future<void>? _refreshFuture;

  List<JmAnnouncement> get announcements => _feed.announcements;
  DateTime get updatedAt => _feed.updatedAt;
  DateTime? get lastCheckedAt => _lastCheckedAt;
  String? get lastError => _lastError;
  bool get isRefreshing => _isRefreshing;

  List<JmAnnouncement> get activeAnnouncements {
    final now = DateTime.now().toUtc();
    final result = _feed.announcements
        .where((item) => item.isActiveAt(now))
        .toList(growable: false);
    result.sort((a, b) {
      if (a.isImportant != b.isImportant) return a.isImportant ? -1 : 1;
      return b.publishedAt.compareTo(a.publishedAt);
    });
    return result;
  }

  List<JmAnnouncement> get unreadAnnouncements => activeAnnouncements
      .where((item) => !_acknowledged.contains(item.id))
      .toList(growable: false);

  int get unreadCount => unreadAnnouncements.length;

  JmAnnouncement? get nextEligible {
    final now = DateTime.now().toUtc();
    for (final item in activeAnnouncements) {
      if (_acknowledged.contains(item.id)) continue;
      final snoozed = _snoozedUntil[item.id];
      if (snoozed != null && snoozed.isAfter(now)) continue;
      return item;
    }
    return null;
  }

  JmAnnouncement? announcementById(String id) {
    for (final item in _feed.announcements) {
      if (item.id == id) return item;
    }
    return null;
  }

  bool isAcknowledged(String id) => _acknowledged.contains(id);

  bool isSnoozed(String id) {
    final until = _snoozedUntil[id];
    return until != null && until.isAfter(DateTime.now().toUtc());
  }

  Future<void> bootstrap() {
    return _bootstrapFuture ??= _loadBundledFallback();
  }

  Future<void> refresh({bool force = false}) {
    final active = _refreshFuture;
    if (active != null) return active;
    final last = _lastCheckedAt;
    if (!force &&
        last != null &&
        DateTime.now().toUtc().difference(last) < foregroundRefreshInterval) {
      return Future.value();
    }
    final future = _refreshRemote();
    _refreshFuture = future.whenComplete(() => _refreshFuture = null);
    return _refreshFuture!;
  }

  Future<void> refreshIfStale() => refresh(force: false);

  Future<void> snoozeToday(String id) async {
    final now = DateTime.now();
    _snoozedUntil[id] = DateTime(now.year, now.month, now.day + 1).toUtc();
    await _persist();
    notifyListeners();
  }

  Future<void> acknowledge(String id) async {
    _acknowledged.add(id);
    _snoozedUntil.remove(id);
    await _persist();
    notifyListeners();
  }

  Future<void> _refreshRemote() async {
    await bootstrap();
    _isRefreshing = true;
    _lastError = null;
    notifyListeners();
    try {
      for (final url in _remoteUrls) {
        try {
          final raw = await _fetcher(url);
          if (raw == null || raw.trim().isEmpty) continue;
          final feed = decodeRemoteFeed(raw);
          _feed = feed;
          _loaded = true;
          _lastCheckedAt = DateTime.now().toUtc();
          _lastError = null;
          await Future.wait([
            _prefs.setString(cacheKey, feed.toJsonString()),
            _prefs.setString(lastCheckedKey, _lastCheckedAt!.toIso8601String()),
          ]);
          return;
        } catch (_) {
          // 单个 GitHub 入口失败时继续尝试镜像。
        }
      }
      _lastError = '暂时无法获取远程公告，已保留上次内容';
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> _loadBundledFallback() async {
    if (_loaded) return;
    try {
      final raw = await rootBundle.loadString('assets/data/announcements.json');
      _feed = JmAnnouncementFeed.fromJsonString(raw);
      _loaded = true;
      notifyListeners();
    } catch (_) {
      _feed = JmAnnouncementFeed.empty();
      _loaded = true;
    }
  }

  void _restoreLocalState() {
    final cached = _prefs.getString(cacheKey);
    if (cached != null && cached.trim().isNotEmpty) {
      try {
        _feed = JmAnnouncementFeed.fromJsonString(cached);
        _loaded = true;
      } catch (_) {}
    }
    _lastCheckedAt = DateTime.tryParse(
      _prefs.getString(lastCheckedKey) ?? '',
    )?.toUtc();
    _restoreSet(acknowledgedKey, _acknowledged);
    final raw = _prefs.getString(snoozedKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      for (final entry in decoded.entries) {
        final value = DateTime.tryParse(entry.value?.toString() ?? '');
        if (value != null) _snoozedUntil[entry.key.toString()] = value.toUtc();
      }
    } catch (_) {}
  }

  void _restoreSet(String key, Set<String> target) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) target.addAll(decoded.map((item) => '$item'));
    } catch (_) {}
  }

  Future<void> _persist() async {
    await Future.wait([
      _prefs.setString(
        acknowledgedKey,
        jsonEncode(_acknowledged.toList(growable: false)),
      ),
      _prefs.setString(
        snoozedKey,
        jsonEncode({
          for (final entry in _snoozedUntil.entries)
            entry.key: entry.value.toIso8601String(),
        }),
      ),
    ]);
  }

  static JmAnnouncementFeed decodeRemoteFeed(String raw) {
    var body = raw.trim();
    dynamic decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      decoded = null;
    }
    if (decoded is Map && decoded['content'] is String) {
      if (decoded['encoding']?.toString().toLowerCase() == 'base64') {
        body = utf8.decode(
          base64Decode(
            (decoded['content'] as String).replaceAll(RegExp(r'\s+'), ''),
          ),
        );
      }
    }
    return JmAnnouncementFeed.fromJsonString(body);
  }

  static Future<String?> fetchRemoteText(String url) async {
    final response =
        await Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 12),
          ),
        ).get<String>(
          url,
          options: Options(
            responseType: ResponseType.plain,
            headers: {
              'Accept': url.contains('api.github.com')
                  ? 'application/vnd.github.raw+json'
                  : '*/*',
            },
          ),
        );
    return response.data;
  }
}
