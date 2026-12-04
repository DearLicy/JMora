import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class JmPreferenceKeys {
  static const autoSelectRoute = 'jmora.auto_select_route.v1';
  static const preloadCovers = 'jmora.preload_covers.v1';
  static const preloadLimit = 'jmora.preload_limit.v1';
  static const readerMode = 'jmora.reader_mode.v1';
  static const readerFitWidth = 'jmora.reader_fit_width.v1';
  static const readerTapToTurn = 'jmora.reader_tap_to_turn.v1';
  static const infiniteScroll = 'jmora.infinite_scroll.v1';
  static const language = 'jmora.language.v1';
  static const autoCheckUpdate = 'jmora.auto_check_update.v1';
  static const announcementPopup = 'jmora.announcement_popup.v1';
  static const unreadBadges = 'jmora.unread_badges.v1';
  static const searchHistory = 'jmora.search_history.v1';
}

class JmPreferencesController extends ChangeNotifier {
  JmPreferencesController(this._prefs);

  final SharedPreferences _prefs;

  bool get autoSelectRoute =>
      _prefs.getBool(JmPreferenceKeys.autoSelectRoute) ?? true;
  bool get preloadCovers =>
      _prefs.getBool(JmPreferenceKeys.preloadCovers) ?? true;
  int get preloadLimit =>
      (_prefs.getInt(JmPreferenceKeys.preloadLimit) ?? 14).clamp(4, 40);
  String get readerMode =>
      _prefs.getString(JmPreferenceKeys.readerMode) ?? 'vertical';
  bool get readerFitWidth =>
      _prefs.getBool(JmPreferenceKeys.readerFitWidth) ?? true;
  bool get readerTapToTurn =>
      _prefs.getBool(JmPreferenceKeys.readerTapToTurn) ?? true;
  bool get infiniteScroll =>
      _prefs.getBool(JmPreferenceKeys.infiniteScroll) ?? true;
  String get language => _prefs.getString(JmPreferenceKeys.language) ?? 'TW';
  bool get autoCheckUpdate =>
      _prefs.getBool(JmPreferenceKeys.autoCheckUpdate) ?? true;
  bool get announcementPopup =>
      _prefs.getBool(JmPreferenceKeys.announcementPopup) ?? true;
  bool get unreadBadges =>
      _prefs.getBool(JmPreferenceKeys.unreadBadges) ?? true;

  Future<void> setAutoSelectRoute(bool value) =>
      _setBool(JmPreferenceKeys.autoSelectRoute, value);
  Future<void> setPreloadCovers(bool value) =>
      _setBool(JmPreferenceKeys.preloadCovers, value);
  Future<void> setReaderFitWidth(bool value) =>
      _setBool(JmPreferenceKeys.readerFitWidth, value);
  Future<void> setReaderTapToTurn(bool value) =>
      _setBool(JmPreferenceKeys.readerTapToTurn, value);
  Future<void> setInfiniteScroll(bool value) =>
      _setBool(JmPreferenceKeys.infiniteScroll, value);
  Future<void> setAutoCheckUpdate(bool value) =>
      _setBool(JmPreferenceKeys.autoCheckUpdate, value);
  Future<void> setAnnouncementPopup(bool value) =>
      _setBool(JmPreferenceKeys.announcementPopup, value);
  Future<void> setUnreadBadges(bool value) =>
      _setBool(JmPreferenceKeys.unreadBadges, value);

  Future<void> setPreloadLimit(int value) async {
    await _prefs.setInt(JmPreferenceKeys.preloadLimit, value.clamp(4, 40));
    notifyListeners();
  }

  Future<void> setReaderMode(String value) async {
    final normalized = value == 'paged' ? 'paged' : 'vertical';
    await _prefs.setString(JmPreferenceKeys.readerMode, normalized);
    notifyListeners();
  }

  Future<void> setLanguage(String value) async {
    final normalized = value == 'CN' ? 'CN' : 'TW';
    await _prefs.setString(JmPreferenceKeys.language, normalized);
    notifyListeners();
  }

  Future<void> _setBool(String key, bool value) async {
    await _prefs.setBool(key, value);
    notifyListeners();
  }
}
