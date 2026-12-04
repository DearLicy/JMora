import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/jm_models.dart';
import '../models/jm_movie_models.dart';
import '../services/jm_web_relay.dart';
import 'jm_crypto.dart';

const String kJmVersion = '2.1.14';
const String kJmFallbackHostCode =
    'X+bnzYIcwF6C7Rd3T7njPM0aeKgOoB+o/+lwS/klMzdv/yrVPk0UikahXv/MGxHqaSCwOCfGQjX0QpMpSxvr4+vsg/4ohUY8jspsJ7gSoQU5ANBMM99J2WtKxGgIBLq9PjCaS/34KK9HSiLJdaXz40oGSEHkBl8L0tTfPRC+dmPlp2CJ/97anZkSqForX+hTFgVoS0BZl/gXUQdF2njjAjgJwg13qbTJd3QB0CExaztlrC1Z1QGhXNjxM0Zk5v8i8JoPtTe7LWW55r96oLJrDOG60uspZxlV+Jp3FOdRXFH++Mann1Vo88iv9kbTa1f1FkaUCEgPpxNKmnCpnNUhNgCZExIlg7RcQQ6Ru+ys1D4+GAhA3Z1gUDMsYIit/bD8H30ZoBip59iW0Nx4haPYM5Pb9GyYRAkIJfQRP46w1JQXMPir0MCxMnvFahb0xzOULRx+WBrOe/oMKD1Dsohhxw==';

const List<String> kJmManifestUrls = [
  'https://rup4a04-c02.tos-cn-hongkong.bytepluses.com/newsvr-2025.txt',
  'https://rup4a04-c01.tos-ap-southeast-1.bytepluses.com/newsvr-2025.txt',
  'https://rup4a04-c03.tos-cn-beijing.bytepluses.com.cn/newsvr-2025.txt',
];

class JmApiException implements Exception {
  const JmApiException(this.message, {this.code, this.uri});

  final String message;
  final int? code;
  final String? uri;

  @override
  String toString() => message;
}

class JmApi {
  JmApi({Dio? dio, Dio? publicDio})
    : _dio = dio ?? _buildDio(),
      _publicDio = publicDio ?? _buildDio();

  final Dio _dio;
  final Dio _publicDio;

  String _baseUrl = '';
  String _imageHost = '';
  String _mainWebHost = '18comic.vip';
  String selectedImageSource = '1';
  List<JmRoute> _routes = const [];
  JmAppSettings _settings = JmAppSettings.empty();
  JmUser? user;

  String get baseUrl => _baseUrl;
  String get imageHost => _imageHost;
  String get mainWebHost => _mainWebHost;
  List<JmRoute> get routes => List.unmodifiable(_routes);
  JmAppSettings get settings => _settings;
  JmRoute? get currentRoute {
    final host = Uri.tryParse(_baseUrl)?.host;
    if (host == null || host.isEmpty) return null;
    for (final route in _routes) {
      if (route.host == host) return route;
    }
    return null;
  }

  bool get isLoggedIn => user?.isLoggedIn ?? false;

  static Dio _buildDio() {
    return Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 16),
        receiveTimeout: const Duration(seconds: 24),
        sendTimeout: const Duration(seconds: 24),
        followRedirects: true,
        validateStatus: (status) => status != null && status < 600,
      ),
    );
  }

  void setRouteHost(String host) {
    final normalized = host
        .trim()
        .replaceAll(RegExp(r'^https?://'), '')
        .replaceAll(RegExp(r'/+$'), '');
    if (normalized.isEmpty) return;
    _baseUrl = 'https://$normalized/';
  }

  Map<String, String> _headers({int? timestamp, String? token}) {
    final ts = timestamp ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return {
      'Accept': 'application/json',
      'User-Agent':
          'Mozilla/5.0 (Linux; Android 9; V1938CT Build/PQ3A.190705.11211812; wv) '
          'AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 '
          'Chrome/91.0.4472.114 Safari/537.36',
      'Tokenparam': JmCrypto.tokenParam(ts, version: kJmVersion),
      'Token': token ?? JmCrypto.tokenFor(ts),
      'X-Requested-With': 'com.JMComic3.app',
      'Accept-Language': 'zh-CN,zh;q=0.9,en-US;q=0.8,en;q=0.7',
    };
  }

  Future<List<JmRoute>> discoverRoutes() async {
    for (final manifest in kJmManifestUrls) {
      try {
        final response = await _publicDio.get<String>(
          jmRelayUrl(manifest),
          options: Options(responseType: ResponseType.plain),
        );
        final body = response.data;
        if (body == null || body.isEmpty) continue;
        final decoded = JmCrypto.decryptHost(body);
        final routes = _parseRoutes(jsonDecode(decoded));
        if (routes.isNotEmpty) {
          _routes = routes;
          return routes;
        }
      } catch (_) {
        // The app has an embedded host manifest for restricted networks.
      }
    }
    final decoded = JmCrypto.decryptHost(kJmFallbackHostCode);
    _routes = _parseRoutes(jsonDecode(decoded));
    if (_routes.isEmpty) {
      throw const JmApiException('所有线路清单均不可用');
    }
    return _routes;
  }

  List<JmRoute> _parseRoutes(dynamic value) {
    final json = jmMap(value);
    final labels = jmList(json['jm3_Server']);
    final fallback = jmStringList(json['Server']);
    final result = <JmRoute>[];
    final seen = <String>{};
    for (final item in labels) {
      final pair = jmList(item);
      if (pair.length < 2) continue;
      final host = jmText(pair[0]).trim();
      if (host.isEmpty || !seen.add(host)) continue;
      result.add(
        JmRoute(host: host, name: jmText(pair[1], '线路${result.length + 1}')),
      );
    }
    for (final host in fallback) {
      if (host.isEmpty || !seen.add(host)) continue;
      result.add(JmRoute(host: host, name: '线路${result.length + 1}'));
    }
    return result;
  }

  Future<List<JmRoute>> probeRoutes() async {
    if (_routes.isEmpty) await discoverRoutes();
    final results = <JmRoute>[];
    for (final route in _routes) {
      final stopwatch = Stopwatch()..start();
      try {
        final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final response = await _publicDio.get<String>(
          '${route.baseUrl}setting',
          queryParameters: {'lang': 'TW', 't': ts},
          options: Options(
            responseType: ResponseType.plain,
            headers: _headers(timestamp: ts),
            receiveTimeout: const Duration(seconds: 8),
          ),
        );
        stopwatch.stop();
        final body = response.data ?? '';
        if (response.statusCode == 200 && body.trim().isNotEmpty) {
          final latency = stopwatch.elapsedMicroseconds / 1000;
          results.add(
            route.copyWith(
              latencyMs: latency,
              speedMbps: latency <= 0 ? null : 1.0,
              status: latency < 800
                  ? JmRouteStatus.smooth
                  : latency < 1800
                  ? JmRouteStatus.normal
                  : JmRouteStatus.slow,
            ),
          );
        } else {
          results.add(route.copyWith(status: JmRouteStatus.offline));
        }
      } catch (_) {
        stopwatch.stop();
        results.add(route.copyWith(status: JmRouteStatus.offline));
      }
    }
    _routes = results;
    return results;
  }

  Future<JmAppSettings> loadSettings({bool probeRoutesFirst = true}) async {
    if (_routes.isEmpty) await discoverRoutes();
    if (probeRoutesFirst) {
      final probed = await probeRoutes();
      final available = probed
          .where((route) => route.status != JmRouteStatus.offline)
          .toList();
      available.sort(
        (a, b) => (a.latencyMs ?? 999999).compareTo(b.latencyMs ?? 999999),
      );
      if (available.isNotEmpty) setRouteHost(available.first.host);
    }
    if (_baseUrl.isEmpty) {
      final available = _routes
          .where((route) => route.status != JmRouteStatus.offline)
          .toList();
      setRouteHost(
        (available.isNotEmpty ? available.first : _routes.first).host,
      );
    }
    final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final data = await _request<Map<String, dynamic>>(
      '/setting',
      query: {'app_img_shunt': selectedImageSource, 'lang': 'TW', 't': ts},
      allowRouteFallback: false,
    );
    _imageHost = jmText(data['img_host']).replaceAll(RegExp(r'/+$'), '');
    _mainWebHost = jmText(data['main_web_host'], '18comic.vip');
    _settings = JmAppSettings.fromJson(
      data,
      baseUrl: _baseUrl,
      routes: _routes,
    );
    if (_settings.imageSources.isNotEmpty &&
        !_settings.imageSources.any((s) => s.key == selectedImageSource)) {
      selectedImageSource = _settings.imageSources.first.key;
    }
    return _settings;
  }

  Future<Map<String, dynamic>> _request<T>(
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? form,
    bool post = false,
    bool allowRouteFallback = true,
  }) async {
    if (_baseUrl.isEmpty) {
      throw const JmApiException('尚未选择或初始化线路');
    }
    final tried = <String>{};
    var lastError = '请求失败';
    final candidates = <String>[_baseUrl];
    if (allowRouteFallback) {
      for (final route in _routes) {
        final url = route.baseUrl;
        if (!candidates.contains(url)) candidates.add(url);
      }
    }
    for (final base in candidates.take(allowRouteFallback ? 4 : 1)) {
      final host = Uri.tryParse(base)?.host ?? base;
      if (!tried.add(host)) continue;
      final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final params = <String, dynamic>{'lang': 'TW', ...?query};
      final options = Options(
        headers: _headers(timestamp: ts),
        responseType: ResponseType.json,
      );
      final currentUser = user;
      if (currentUser != null && currentUser.isLoggedIn) {
        options.headers?['Authorization'] = 'Bearer ${currentUser.token}';
        if (currentUser.session.isNotEmpty) {
          if (kIsWeb) {
            options.headers?['X-JM-Session'] = currentUser.session;
          } else {
            options.headers?['Cookie'] = 'AVS=${currentUser.session}';
          }
        }
      }
      try {
        final targetUri =
            Uri.parse('$base${path.replaceFirst(RegExp(r'^/+'), '')}').replace(
              queryParameters: {
                for (final entry in params.entries) entry.key: '${entry.value}',
              },
            );
        final requestUri = jmRelayUri(targetUri).toString();
        final response = post
            ? await _dio.post<dynamic>(
                requestUri,
                data: FormData.fromMap(form ?? const {}),
                options: options,
              )
            : await _dio.get<dynamic>(requestUri, options: options);
        final outer = response.data is Map
            ? jmMap(response.data)
            : jmMap(jsonDecode(response.data.toString()));
        final code = jmInt(outer['code'], response.statusCode ?? 0);
        if (response.statusCode != null && response.statusCode! >= 400) {
          lastError = 'HTTP ${response.statusCode}';
          continue;
        }
        if (code != 200) {
          lastError = jmText(
            outer['msg'] ?? outer['errorMsg'] ?? outer['message'],
            '接口返回 $code',
          );
          if (code == 401) break;
          continue;
        }
        final rawData = outer['data'];
        dynamic decoded;
        if (rawData is String && rawData.isNotEmpty) {
          final text = JmCrypto.decryptApi(rawData, ts);
          decoded = jsonDecode(text);
        } else {
          decoded = rawData;
        }
        if (decoded is Map) return jmMap(decoded);
        if (decoded is List) return {'items': decoded};
        if (decoded == null) {
          lastError = '接口返回空数据';
          continue;
        }
        return {'value': decoded};
      } catch (error) {
        lastError = error.toString();
      }
    }
    throw JmApiException(lastError);
  }

  Future<List<JmPromoteSection>> getPromote() async {
    final data = await _request<Map<String, dynamic>>('/promote');
    final raw = jmList(data['items'] ?? data['value']);
    if (raw.isEmpty) return const [];
    return raw
        .map(
          (item) =>
              JmPromoteSection.fromJson(jmMap(item), imageHost: _imageHost),
        )
        .where((section) => section.items.isNotEmpty)
        .toList(growable: false);
  }

  Future<JmPagedComics> getLatest(int page) async {
    final data = await _request<Map<String, dynamic>>(
      '/latest',
      query: {'page': page},
    );
    final raw = jmList(data['items'] ?? data['list'] ?? data['value']);
    return JmPagedComics(
      items: raw
          .map(
            (item) =>
                JmComicSummary.fromJson(jmMap(item), imageHost: _imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      total: raw.length,
      page: page,
    );
  }

  Future<JmSearchResult> search(
    String query,
    int page, {
    String order = 'mr',
    String time = 'a',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/search',
      query: {
        'main_tag': 0,
        'search_query': query.trim(),
        'page': page,
        'o': order,
        't': time,
      },
    );
    final result = JmSearchResult.fromJson(
      data,
      page: page,
      imageHost: _imageHost,
    );
    final redirectAid = jmText(data['redirect_aid']);
    if (result.items.isEmpty && redirectAid.isNotEmpty) {
      final album = await getAlbum(redirectAid);
      return JmSearchResult(
        items: [
          JmComicSummary(
            id: album.id,
            name: album.name,
            author: album.authors.join(' / '),
            description: album.description,
            coverUrl: album.coverUrl,
            category: '',
            subCategory: '',
            updateAt: album.addTime,
            addDate: '',
            isFavorite: album.isFavorite,
            liked: album.liked,
          ),
        ],
        total: 1,
        page: page,
        query: query,
      );
    }
    return result;
  }

  Future<JmCategoryCatalog> getCategories() async {
    final data = await _request<Map<String, dynamic>>('/categories');
    return JmCategoryCatalog.fromJson(data);
  }

  Future<JmSearchResult> filterCategory({
    required int page,
    required String category,
    String order = 'mv',
    String time = 'a',
  }) async {
    final suffix = time == 'a' || time.isEmpty ? order : '${order}_$time';
    final data = await _request<Map<String, dynamic>>(
      '/categories/filter',
      query: {'page': page, 'order': '', 'c': category, 'o': suffix},
      allowRouteFallback: true,
    );
    return JmSearchResult.fromJson(data, page: page, imageHost: _imageHost);
  }

  Future<JmComicDetail> getAlbum(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/album',
      query: {'id': id},
    );
    return JmComicDetail.fromJson(data, imageHost: _imageHost);
  }

  Future<JmReadData> getRead(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/comic_read',
      query: {'id': id, 'express': 'off'},
    );
    final read = JmReadData.fromJson(data);
    if (read.images.isEmpty) {
      throw const JmApiException('当前线路没有返回图片，请切换线路后重试');
    }
    return read;
  }

  Future<JmPagedComics> getFavorites({
    int page = 1,
    String folderId = '0',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/favorite',
      query: {'page': page, 'folder_id': folderId, 'o': 'mr'},
    );
    final raw = jmList(data['list']);
    return JmPagedComics(
      items: raw
          .map(
            (item) =>
                JmComicSummary.fromJson(jmMap(item), imageHost: _imageHost),
          )
          .toList(growable: false),
      total: jmInt(data['total']),
      page: page,
    );
  }

  Future<JmPagedComics> getWatchList({int page = 1}) async {
    final data = await _request<Map<String, dynamic>>(
      '/watch_list',
      query: {'page': page},
    );
    final raw = jmList(data['list']);
    return JmPagedComics(
      items: raw
          .map(
            (item) =>
                JmComicSummary.fromJson(jmMap(item), imageHost: _imageHost),
          )
          .toList(growable: false),
      total: jmInt(data['total']),
      page: page,
    );
  }

  Future<JmDailyData> getDaily(String uid) async {
    final data = await _request<Map<String, dynamic>>(
      '/daily',
      query: {'user_id': uid},
    );
    return JmDailyData.fromJson(data);
  }

  Future<String> checkIn(JmDailyData daily) async {
    final data = await _request<Map<String, dynamic>>(
      '/daily_chk',
      form: {'user_id': user?.uid ?? '', 'daily_id': daily.dailyId},
      post: true,
    );
    return jmText(data['msg'], '签到完成');
  }

  Future<String> makeup(JmDailyData daily, DateTime date) async {
    final data = await _request<Map<String, dynamic>>(
      '/daily_chk',
      form: {
        'user_id': user?.uid ?? '',
        'daily_id': daily.dailyId,
        'date':
            '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      },
      post: true,
    );
    return jmText(data['msg'], '补签完成');
  }

  Future<JmFavoriteResult> toggleFavorite(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/favorite',
      form: {'aid': id},
      post: true,
      allowRouteFallback: false,
    );
    return JmFavoriteResult.fromJson(data);
  }

  Future<bool> toggleLike(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/like',
      form: {'id': id},
      post: true,
      allowRouteFallback: false,
    );
    return jmInt(data['code'], 200) == 200 || jmBool(data['status']);
  }

  Future<JmUser> login(String username, String password) async {
    final data = await _request<Map<String, dynamic>>(
      '/login',
      form: {'username': username, 'password': password},
      post: true,
      allowRouteFallback: false,
    );
    final loggedInUser = JmUser.fromJson(data);
    if (!loggedInUser.isLoggedIn) {
      throw const JmApiException('登录未返回有效凭证');
    }
    user = loggedInUser;
    return loggedInUser;
  }

  Future<void> logout() async {
    try {
      await _request<Map<String, dynamic>>(
        '/logout',
        form: const {},
        post: true,
        allowRouteFallback: false,
      );
    } catch (_) {}
    user = null;
  }

  Future<void> recordHistory(String albumId) async {
    if (albumId.isEmpty) return;
    await _request<Map<String, dynamic>>(
      '/watch_list',
      form: {'id': albumId},
      post: true,
      allowRouteFallback: true,
    );
  }

  Future<JmNotificationPage> getNotifications({int page = 1}) async {
    final data = await _request<Map<String, dynamic>>(
      '/notifications',
      query: {'page': page},
    );
    final raw = jmList(data['list'] ?? data['items'] ?? data['value']);
    return JmNotificationPage(
      items: raw
          .map((item) => JmNotificationItem.fromJson(jmMap(item)))
          .where((item) => item.id.isNotEmpty || item.title.isNotEmpty)
          .toList(growable: false),
      unreadCount: jmInt(
        data['unread'] ??
            data['unreadCount'] ??
            data['total_unread'] ??
            data['count'],
      ),
      page: page,
    );
  }

  Future<int> getUnreadNotificationCount() async {
    final data = await _request<Map<String, dynamic>>(
      '/notifications/unreadCount',
    );
    return jmInt(data['unread'] ?? data['count'] ?? data['value']);
  }

  Future<JmMoviePage> getMovies(
    int page, {
    String videoType = 'movie',
    String searchQuery = '',
    String subCategory = '',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/videos',
      query: {
        'page': page,
        'video_type': videoType,
        'search_query': searchQuery.trim(),
        'sub_category': subCategory,
      },
    );
    final container = jmMap(data['data']);
    final raw = jmList(
      data['list'] ?? container['list'] ?? data['items'] ?? data['value'],
    );
    return JmMoviePage(
      items: raw
          .map(
            (item) =>
                JmMovieSummary.fromJson(jmMap(item), imageHost: _imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      total: jmInt(data['total'] ?? container['total'], raw.length),
      page: page,
    );
  }

  Future<JmMovieDetail> getMovie(
    String id, {
    String videoType = 'movie',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/video',
      query: {'id': id, 'video_type': videoType},
    );
    final detail = JmMovieDetail.fromJson(data, imageHost: _imageHost);
    if (detail.video.id.isEmpty) {
      throw const JmApiException('影片信息为空');
    }
    return detail;
  }

  String coverFor(String id) => jmCoverUrl(_imageHost, id);
}
