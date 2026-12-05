import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/jm_api.dart';
import '../auth/jm_preferences_controller.dart';
import '../models/jm_models.dart';

class JmAppController extends ChangeNotifier {
  JmAppController(this.preferences, this.api) {
    _restoreUser();
    _restoreReadingHistory();
  }

  final SharedPreferences preferences;
  final JmApi api;

  static const _tokenKey = 'jm_token';
  static const _userKey = 'jm_user';
  static const _hostKey = 'jm_host';
  static const _imageSourceKey = 'jm_image_source';
  static const _readingPrefix = 'jm_reading_';
  static const _readingHistoryKey = 'jm_reading_history_v1';

  bool _booting = true;
  String? _bootError;
  bool _settingsReady = false;
  JmUser? _user;
  JmRoute? _selectedRoute;
  List<JmRoute> _routes = const [];
  List<JmReadingPosition> _readingHistory = const [];

  bool get booting => _booting;
  String? get bootError => _bootError;
  bool get settingsReady => _settingsReady;
  JmUser? get user => _user;
  bool get isLoggedIn => _user?.isLoggedIn ?? false;
  JmRoute? get selectedRoute => _selectedRoute;
  List<JmRoute> get routes => List.unmodifiable(_routes);
  List<JmReadingPosition> get readingHistory =>
      List.unmodifiable(_readingHistory);
  JmAppSettings get settings => api.settings;

  Future<void> bootstrap() async {
    _booting = true;
    _bootError = null;
    notifyListeners();
    try {
      final storedHost = preferences.getString(_hostKey);
      final webStoredHost = kIsWeb && !JmApi.isWebCorsHost(storedHost)
          ? null
          : storedHost;
      api.selectedImageSource = preferences.getString(_imageSourceKey) ?? '1';
      api.language = preferences.getString(JmPreferenceKeys.language) ?? 'TW';
      if (webStoredHost != null && webStoredHost.isNotEmpty) {
        api.setRouteHost(webStoredHost);
      }
      final routes = await api.discoverRoutes();
      _routes = routes;
      if (webStoredHost == null ||
          webStoredHost.isEmpty ||
          !routes.any((route) => route.host == webStoredHost)) {
        await _connectWithRetry();
      } else {
        _selectedRoute = routes.firstWhere(
          (route) => route.host == webStoredHost,
        );
        try {
          await api.loadSettings(probeRoutesFirst: false);
        } catch (_) {
          await _connectWithRetry();
        }
      }
      _settingsReady = true;
      await preferences.setString(
        _hostKey,
        api.currentRoute?.host ?? _selectedRoute?.host ?? '',
      );
      await preferences.setString(_imageSourceKey, api.selectedImageSource);
      _booting = false;
      notifyListeners();
    } catch (error) {
      _bootError = error.toString();
      _booting = false;
      notifyListeners();
    }
  }

  Future<void> retry() => bootstrap();

  void _restoreUser() {
    final raw = preferences.getString(_userKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final user = JmUser.fromJson(jmMap(jsonDecode(raw)));
      if (user.isLoggedIn) {
        _user = user;
        api.user = user;
      }
    } catch (_) {
      preferences.remove(_userKey);
    }
  }

  Future<void> _selectRoute(JmRoute route, {bool notify = true}) async {
    _selectedRoute = route;
    api.setRouteHost(route.host);
    await preferences.setString(_hostKey, route.host);
    if (notify) notifyListeners();
  }

  Future<void> _loadSettingsWithFallback(List<JmRoute> routes) async {
    Object? lastError;
    for (final route in routes) {
      try {
        _selectedRoute = route;
        api.setRouteHost(route.host);
        await api.loadSettings(probeRoutesFirst: false);
        await preferences.setString(_hostKey, route.host);
        return;
      } catch (error) {
        lastError = error;
      }
    }
    throw lastError ?? const JmApiException('没有可用线路');
  }

  Future<void> _connectWithRetry() async {
    Object? lastError;
    final rounds = kIsWeb ? 3 : 1;
    for (var round = 0; round < rounds; round++) {
      if (round > 0) {
        await Future<void>.delayed(Duration(milliseconds: 240 * round));
      }
      final probed = await api.probeRoutes();
      _routes = probed;
      final ordered =
          <JmRoute>[
            ...probed.where((route) => route.status != JmRouteStatus.offline),
            ...probed.where((route) => route.status == JmRouteStatus.offline),
          ]..sort((a, b) {
            final aOffline = a.status == JmRouteStatus.offline;
            final bOffline = b.status == JmRouteStatus.offline;
            if (aOffline != bOffline) return aOffline ? 1 : -1;
            return (a.latencyMs ?? 999999).compareTo(b.latencyMs ?? 999999);
          });
      try {
        await _loadSettingsWithFallback(ordered);
        return;
      } catch (error) {
        lastError = error;
      }
    }
    throw lastError ?? const JmApiException('线路暂时不可用，请稍后重试');
  }

  Future<void> selectRoute(JmRoute route) async {
    await _selectRoute(route);
    try {
      await api.loadSettings(probeRoutesFirst: false);
      _settingsReady = true;
      await preferences.setString(_imageSourceKey, api.selectedImageSource);
    } catch (error) {
      _bootError = error.toString();
      await _loadSettingsWithFallback(
        _routes
            .where((candidate) => candidate.host != route.host)
            .toList(growable: false),
      );
      _bootError = null;
      _settingsReady = true;
    }
    notifyListeners();
  }

  Future<List<JmRoute>> refreshRoutes() async {
    final probed = await api.probeRoutes(exhaustive: true);
    _routes = probed;
    notifyListeners();
    return probed;
  }

  Future<void> changeImageSource(String key) async {
    api.selectedImageSource = key;
    await preferences.setString(_imageSourceKey, key);
    await api.loadSettings(probeRoutesFirst: false);
    _settingsReady = true;
    notifyListeners();
  }

  Future<void> setLanguage(String language) async {
    api.language = language == 'CN' ? 'CN' : 'TW';
    await preferences.setString(JmPreferenceKeys.language, api.language);
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    final user = await api.login(username, password);
    _user = user;
    await preferences.setString(_userKey, jsonEncode(user.toJson()));
    await preferences.setString(_tokenKey, user.token);
    notifyListeners();
  }

  Future<void> replaceUser(JmUser user) async {
    _user = user;
    api.user = user;
    await preferences.setString(_userKey, jsonEncode(user.toJson()));
    await preferences.setString(_tokenKey, user.token);
    notifyListeners();
  }

  Future<void> logout() async {
    await api.logout();
    _user = null;
    await preferences.remove(_userKey);
    await preferences.remove(_tokenKey);
    notifyListeners();
  }

  Future<void> refreshUser() async {
    final current = _user;
    if (current == null) return;
    // The API has no dedicated refresh endpoint; the login response is the
    // source of the current coin/experience values and remains valid locally.
    notifyListeners();
  }

  JmReadingPosition? readingPositionFor(String albumId) {
    final raw = preferences.getString('$_readingPrefix$albumId');
    if (raw == null || raw.isEmpty) return null;
    try {
      return JmReadingPosition.fromJson(jmMap(jsonDecode(raw)));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveReadingPosition({
    required String albumId,
    required String readId,
    required String chapterTitle,
    String albumTitle = '',
    String coverUrl = '',
    int page = 1,
  }) async {
    if (albumId.isEmpty || readId.isEmpty) return;
    final position = JmReadingPosition(
      albumId: albumId,
      readId: readId,
      chapterTitle: chapterTitle,
      albumTitle: albumTitle,
      coverUrl: coverUrl,
      page: page,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await preferences.setString(
      '$_readingPrefix$albumId',
      jsonEncode(position.toJson()),
    );
    final next = <JmReadingPosition>[
      position,
      ..._readingHistory.where((item) => item.albumId != albumId),
    ];
    _readingHistory = next.take(50).toList(growable: false);
    await _persistReadingHistory();
    notifyListeners();
  }

  Future<void> clearReadingPosition(String albumId) async {
    await preferences.remove('$_readingPrefix$albumId');
  }

  Future<void> removeReadingHistory(String albumId) async {
    _readingHistory = _readingHistory
        .where((item) => item.albumId != albumId)
        .toList(growable: false);
    await preferences.remove('$_readingPrefix$albumId');
    await _persistReadingHistory();
    notifyListeners();
  }

  Future<void> clearReadingHistory() async {
    final ids = _readingHistory.map((item) => item.albumId).toSet();
    for (final id in ids) {
      await preferences.remove('$_readingPrefix$id');
    }
    _readingHistory = const [];
    await preferences.remove(_readingHistoryKey);
    notifyListeners();
  }

  void _restoreReadingHistory() {
    final raw = preferences.getString(_readingHistoryKey);
    if (raw == null || raw.isEmpty) {
      _readingHistory = const [];
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      _readingHistory = (decoded is List ? decoded : const [])
          .map((item) => JmReadingPosition.fromJson(jmMap(item)))
          .where((item) => item.albumId.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      _readingHistory = const [];
    }
  }

  Future<void> _persistReadingHistory() async {
    await preferences.setString(
      _readingHistoryKey,
      jsonEncode(_readingHistory.map((item) => item.toJson()).toList()),
    );
  }

  void clearBootError() {
    _bootError = null;
    notifyListeners();
  }
}
