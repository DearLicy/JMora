import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/jm_creator_models.dart';
import '../models/jm_extended_models.dart';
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

/// Browser-friendly APP hosts that currently return CORS headers and allow
/// the two authentication headers used by the APP API. They are appended to
/// the manifest routes so Web can use the same direct API path as native.
const List<String> kJmWebCorsHosts = [
  'www.cdngwc.net',
  'www.cdngwc.club',
  'www.cdnutc.cc',
  'www.cdnbtd.cc',
  'www.cdnutc.club',
  'www.cdnutc.me',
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
  String language = 'TW';
  String selectedImageSource = '1';
  List<JmRoute> _routes = const [];
  JmAppSettings _settings = JmAppSettings.empty();
  JmUser? user;
  final Map<String, ({DateTime at, JmComicDetail value})> _albumCache = {};
  final Map<String, Future<JmComicDetail>> _albumInFlight = {};
  final Map<String, ({DateTime at, JmReadData value})> _readCache = {};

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
      if (!kIsWeb)
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 9; V1938CT Build/PQ3A.190705.11211812; wv) '
            'AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 '
            'Chrome/91.0.4472.114 Safari/537.36',
      'Tokenparam': JmCrypto.tokenParam(ts, version: kJmVersion),
      'Token': token ?? JmCrypto.tokenFor(ts),
      if (!kIsWeb) 'X-Requested-With': 'com.JMComic3.app',
      if (!kIsWeb) 'Accept-Language': 'zh-CN,zh;q=0.9,en-US;q=0.8,en;q=0.7',
    };
  }

  static void _throwIfCancelled(CancelToken? cancelToken) {
    final error = cancelToken?.cancelError;
    if (error != null) throw error;
  }

  Future<List<JmRoute>> discoverRoutes({CancelToken? cancelToken}) async {
    _throwIfCancelled(cancelToken);
    for (final manifest in kJmManifestUrls) {
      try {
        final response = await _publicDio.get<String>(
          jmRelayUrl(manifest),
          options: Options(responseType: ResponseType.plain),
          cancelToken: cancelToken,
        );
        _throwIfCancelled(cancelToken);
        final body = response.data;
        if (body == null || body.isEmpty) continue;
        final decoded = JmCrypto.decryptHost(body);
        final routes = _withWebFallbacks(_parseRoutes(jsonDecode(decoded)));
        if (routes.isNotEmpty) {
          _routes = routes;
          return routes;
        }
      } catch (_) {
        _throwIfCancelled(cancelToken);
        // The app has an embedded host manifest for restricted networks.
      }
    }
    final decoded = JmCrypto.decryptHost(kJmFallbackHostCode);
    _routes = _withWebFallbacks(_parseRoutes(jsonDecode(decoded)));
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

  List<JmRoute> _withWebFallbacks(List<JmRoute> routes) {
    if (kIsWeb) {
      final byHost = {for (final route in routes) route.host: route};
      final result = <JmRoute>[];
      final seen = <String>{};
      for (final host in kJmWebCorsHosts) {
        if (seen.add(host)) {
          result.add(byHost[host] ?? JmRoute(host: host, name: 'Web CORS 线路'));
        }
      }
      for (final route in routes) {
        if (seen.add(route.host)) result.add(route);
      }
      return result;
    }
    final result = <JmRoute>[...routes];
    final seen = result.map((route) => route.host).toSet();
    for (final host in kJmWebCorsHosts) {
      if (seen.add(host)) {
        result.add(JmRoute(host: host, name: '备用线路'));
      }
    }
    return result;
  }

  static bool isWebCorsHost(String? host) {
    final value = host?.trim().toLowerCase();
    return value != null && kJmWebCorsHosts.contains(value);
  }

  /// Probes route health.
  ///
  /// On the web, the default is a fast probe: it tries browser-friendly routes
  /// in priority order and stops at the first valid `/setting` payload. This
  /// avoids a burst of expected CORS challenge failures during boot. The route
  /// sheet requests an exhaustive probe when the user explicitly tests lines.
  Future<List<JmRoute>> probeRoutes({
    bool exhaustive = false,
    CancelToken? cancelToken,
  }) async {
    if (_routes.isEmpty) await discoverRoutes(cancelToken: cancelToken);
    _throwIfCancelled(cancelToken);
    final results = <JmRoute>[];
    final candidates = _routes;
    for (var index = 0; index < candidates.length; index++) {
      final route = candidates[index];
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
          cancelToken: cancelToken,
        );
        _throwIfCancelled(cancelToken);
        stopwatch.stop();
        final body = response.data ?? '';
        if (_isValidSettingResponse(response.statusCode, body, ts)) {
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
          if (kIsWeb && !exhaustive) {
            results.addAll(candidates.skip(index + 1));
            break;
          }
        } else {
          results.add(route.copyWith(status: JmRouteStatus.offline));
        }
      } catch (_) {
        _throwIfCancelled(cancelToken);
        stopwatch.stop();
        results.add(route.copyWith(status: JmRouteStatus.offline));
      }
    }
    _routes = results;
    return results;
  }

  bool _isValidSettingResponse(int? status, String body, int timestamp) {
    if (status != 200 || body.trim().isEmpty) return false;
    try {
      final outer = jsonDecode(body);
      if (outer is! Map) return false;
      final map = jmMap(outer);
      if (jmInt(map['code']) != 200) return false;
      final data = map['data'];
      if (data is String && data.isNotEmpty) {
        JmCrypto.decryptApi(data, timestamp);
        return true;
      }
      return data is Map || data is List;
    } catch (_) {
      return false;
    }
  }

  Future<JmAppSettings> loadSettings({
    bool probeRoutesFirst = true,
    CancelToken? cancelToken,
  }) async {
    if (_routes.isEmpty) await discoverRoutes(cancelToken: cancelToken);
    _throwIfCancelled(cancelToken);
    if (probeRoutesFirst) {
      final probed = await probeRoutes(cancelToken: cancelToken);
      _throwIfCancelled(cancelToken);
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
      cancelToken: cancelToken,
    );
    _throwIfCancelled(cancelToken);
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
    Map<String, dynamic>? jsonBody,
    bool post = false,
    bool allowRouteFallback = true,
    int maxAttempts = 2,
    CancelToken? cancelToken,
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
    for (final base in candidates.take(allowRouteFallback ? 8 : 1)) {
      final host = Uri.tryParse(base)?.host ?? base;
      if (!tried.add(host)) continue;
      for (var attempt = 0; attempt < maxAttempts; attempt++) {
        _throwIfCancelled(cancelToken);
        final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final params = <String, dynamic>{
          'lang': language,
          ...?query,
          if (!(query?.containsKey('t') ?? false)) 't': ts,
          '_': ts,
        };
        final options = Options(
          headers: _headers(timestamp: ts),
          responseType: ResponseType.json,
        );
        final currentUser = user;
        if (kIsWeb && currentUser != null && currentUser.isLoggedIn) {
          options.extra = {'withCredentials': true};
        }
        if (currentUser != null && currentUser.isLoggedIn) {
          options.headers?['Authorization'] = 'Bearer ${currentUser.token}';
          if (!kIsWeb && currentUser.session.isNotEmpty) {
            options.headers?['Cookie'] = 'AVS=${currentUser.session}';
          }
        }
        try {
          final targetUri =
              Uri.parse(
                '$base${path.replaceFirst(RegExp(r'^/+'), '')}',
              ).replace(
                queryParameters: {
                  for (final entry in params.entries)
                    entry.key: '${entry.value}',
                },
              );
          final requestUri = jmRelayUri(targetUri).toString();
          final response = post
              ? await _dio.post<dynamic>(
                  requestUri,
                  data: jsonBody ?? FormData.fromMap(form ?? const {}),
                  options: options,
                  cancelToken: cancelToken,
                )
              : await _dio.get<dynamic>(
                  requestUri,
                  options: options,
                  cancelToken: cancelToken,
                );
          _throwIfCancelled(cancelToken);
          final outer = response.data is Map
              ? jmMap(response.data)
              : jmMap(jsonDecode(response.data.toString()));
          final code = jmInt(outer['code'], response.statusCode ?? 0);
          if (response.statusCode != null && response.statusCode! >= 400) {
            lastError = 'HTTP ${response.statusCode}';
            await _retryDelay(attempt);
            continue;
          }
          if (code != 200) {
            lastError = jmText(
              outer['msg'] ?? outer['errorMsg'] ?? outer['message'],
              '接口返回 $code',
            );
            if (code == 401) break;
            await _retryDelay(attempt);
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
            await _retryDelay(attempt);
            continue;
          }
          _rememberHealthyBase(base);
          return {'value': decoded};
        } on DioException catch (error) {
          _throwIfCancelled(cancelToken);
          if (kDebugMode) {
            debugPrint(
              'JM API ${error.requestOptions.uri}: '
              '${error.type.name} ${error.message ?? ''}',
            );
          }
          lastError = '线路暂时不可用，请稍后重试';
          // A browser connection/CORS failure on one host must not prevent the
          // remaining Web-safe hosts from being tried. This is especially
          // important for larger /tasks responses that some routes reject.
          await _retryDelay(attempt);
        } catch (error) {
          _throwIfCancelled(cancelToken);
          lastError = error.toString();
          await _retryDelay(attempt);
        }
      }
    }
    throw JmApiException(lastError);
  }

  static Future<void> _retryDelay(int attempt) async {
    if (attempt == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }
  }

  void _rememberHealthyBase(String base) {
    final host = Uri.tryParse(base)?.host;
    if (host == null || host.isEmpty) return;
    _baseUrl = 'https://$host/';
    final index = _routes.indexWhere((route) => route.host == host);
    if (index <= 0) return;
    final route = _routes.removeAt(index);
    _routes.insert(0, route);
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

  Future<JmCreatorAuthorPage> getCreatorAuthors({int page = 1}) async {
    final data = await _request<Map<String, dynamic>>(
      '/creator_author',
      query: {'page': page},
    );
    return JmCreatorAuthorPage.fromJson(
      data,
      page: page,
      imageHost: _imageHost,
    );
  }

  Future<JmCreatorWorkListPage> getCreatorWorks({
    int page = 1,
    String language = '',
    String source = '',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/creator_work',
      query: {'page': page, 'language': language, 'source': source},
    );
    return JmCreatorWorkListPage.fromJson(
      data,
      page: page,
      imageHost: _imageHost,
    );
  }

  Future<JmCreatorProfile> getCreatorProfile({
    required String creatorId,
    String language = '',
    String source = '',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/creator_author_work',
      query: {'id': creatorId, 'lang': language, 'source': source},
    );
    return JmCreatorProfile.fromJson(data, imageHost: _imageHost);
  }

  Future<JmCreatorWorkInfo> getCreatorWorkInfo({required String workId}) async {
    final data = await _request<Map<String, dynamic>>(
      '/creator_work_info',
      query: {'id': workId},
    );
    return JmCreatorWorkInfo.fromJson(data, imageHost: _imageHost);
  }

  Future<JmCreatorWorkDetail> getCreatorWorkDetail({
    required String workId,
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/creator_work_info_detail',
      query: {'id': workId},
    );
    return JmCreatorWorkDetail.fromJson(data, imageHost: _imageHost);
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

  Future<JmComicDetail> getAlbum(String id) {
    final normalized = id.trim();
    final cached = _albumCache[normalized];
    if (cached != null &&
        DateTime.now().difference(cached.at) < const Duration(minutes: 3)) {
      return Future.value(cached.value);
    }
    final running = _albumInFlight[normalized];
    if (running != null) return running;
    late final Future<JmComicDetail> future;
    future = _requestAlbum(normalized).whenComplete(() {
      _albumInFlight.remove(normalized);
    });
    _albumInFlight[normalized] = future;
    return future;
  }

  Future<JmComicDetail> _requestAlbum(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/album',
      query: {'id': id},
    );
    final detail = JmComicDetail.fromJson(data, imageHost: _imageHost);
    _albumCache[id] = (at: DateTime.now(), value: detail);
    return detail;
  }

  Future<void> prefetchAlbum(String id) async {
    if (id.trim().isEmpty) return;
    try {
      await getAlbum(id);
    } catch (_) {
      // 悬停预取失败时保留正常点击加载路径。
    }
  }

  Future<JmReadData> getRead(String id) async {
    final normalized = id.trim();
    final cached = _readCache[normalized];
    if (cached != null &&
        DateTime.now().difference(cached.at) < const Duration(minutes: 6)) {
      return cached.value;
    }
    final data = await _request<Map<String, dynamic>>(
      '/comic_read',
      query: {'id': normalized, 'express': 'off'},
    );
    final read = JmReadData.fromJson(data);
    if (read.images.isEmpty) {
      throw const JmApiException('当前线路没有返回图片，请切换线路后重试');
    }
    _readCache[normalized] = (at: DateTime.now(), value: read);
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
    _albumCache.remove(id);
    final data = await _request<Map<String, dynamic>>(
      '/favorite',
      form: {'aid': id},
      post: true,
      allowRouteFallback: false,
    );
    return JmFavoriteResult.fromJson(data);
  }

  Future<JmFavoriteResult> editFavoriteFolder({
    required String type,
    required String folderName,
    String folderId = '',
    String albumId = '',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/favorite_folder',
      form: {
        'type': type,
        'folder_id': folderId,
        'folder_name': folderName.trim(),
        'aid': albumId,
      },
      post: true,
      allowRouteFallback: false,
    );
    return JmFavoriteResult.fromJson(data);
  }

  Future<bool> toggleLike(String id) async {
    _albumCache.remove(id);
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
    _albumCache.clear();
    _readCache.clear();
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
    _albumCache.clear();
    _readCache.clear();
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
      total: jmInt(data['total'] ?? data['count']),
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
            (item) => JmMovieSummary.fromJson(
              jmMap(item),
              imageHost: _imageHost,
              videoTypeOverride: videoType,
            ),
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
    final detail = JmMovieDetail.fromJson(
      data,
      imageHost: _imageHost,
      videoTypeOverride: videoType,
    );
    if (detail.video.id.isEmpty) {
      throw const JmApiException('影片信息为空');
    }
    return detail;
  }

  Future<List<String>> getHotTags() async {
    final data = await _request<Map<String, dynamic>>('/hot_tags');
    return jmList(data['items'] ?? data['value'])
        .map((item) => jmText(item).trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<JmComicSummary>> getRandomRecommend() async {
    final data = await _request<Map<String, dynamic>>('/random_recommend');
    return jmList(data['items'] ?? data['list'] ?? data['value'])
        .map(
          (item) => JmComicSummary.fromJson(jmMap(item), imageHost: _imageHost),
        )
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
  }

  Future<JmWeeklyCatalog> getWeeklyCatalog() async {
    final data = await _request<Map<String, dynamic>>('/week');
    return JmWeeklyCatalog.fromJson(data);
  }

  Future<JmPagedComics> getWeeklyComics({
    required String categoryId,
    required String type,
    int page = 1,
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/week/filter',
      query: {'page': page, 'category': categoryId, 'type': type},
    );
    final raw = jmList(data['list'] ?? data['items'] ?? data['value']);
    return JmPagedComics(
      items: raw
          .map(
            (item) =>
                JmComicSummary.fromJson(jmMap(item), imageHost: _imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      total: jmInt(data['total'], raw.length),
      page: page,
    );
  }

  Future<JmBlogPage> getBlogs({int page = 1}) async {
    final data = await _request<Map<String, dynamic>>(
      '/blogs',
      query: {'page': page},
    );
    final raw = jmList(data['list'] ?? data['items'] ?? data['value']);
    return JmBlogPage(
      items: raw
          .map((item) => JmBlog.fromJson(jmMap(item), imageHost: _imageHost))
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      total: jmInt(data['count'] ?? data['total'], raw.length),
      page: page,
    );
  }

  Future<JmBlog> getBlog(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/blog',
      query: {'id': id},
    );
    final info = jmMap(data['info']).isEmpty ? data : jmMap(data['info']);
    final blog = JmBlog.fromJson(info, imageHost: _imageHost);
    return blog.id.isEmpty ? blog.copyWith(id: id) : blog;
  }

  Future<JmForumPage> getForum({
    int page = 1,
    String mode = '',
    String comicId = '',
    String novelId = '',
  }) async {
    final query = <String, dynamic>{'page': page};
    if (mode.isNotEmpty) query['mode'] = mode;
    if (comicId.isNotEmpty) query['aid'] = comicId;
    if (novelId.isNotEmpty) query['nid'] = novelId;
    final data = await _request<Map<String, dynamic>>('/forum', query: query);
    final raw = jmList(data['list'] ?? data['items'] ?? data['value']);
    return JmForumPage(
      items: raw
          .map(
            (item) => JmForumPost.fromJson(jmMap(item), imageHost: _imageHost),
          )
          .where((item) => item.id.isNotEmpty || item.plainContent.isNotEmpty)
          .toList(growable: false),
      total: jmInt(data['total'], raw.length),
      page: page,
    );
  }

  Future<JmGameCatalog> getGames({
    int page = 1,
    String category = '',
    String gameType = '',
    String query = '',
  }) async {
    final params = <String, dynamic>{'page': page};
    if (category.isNotEmpty) params['category'] = category;
    if (gameType.isNotEmpty) params['game_type'] = gameType;
    if (query.trim().isNotEmpty) params['search'] = query.trim();
    final data = await _request<Map<String, dynamic>>(
      '/allgames',
      query: params,
    );
    return JmGameCatalog.fromJson(data, page: page, imageHost: _imageHost);
  }

  Future<JmGame> getGame(String id) async {
    final data = await _request<Map<String, dynamic>>('/game/$id');
    final info = jmMap(data['info']).isEmpty ? data : jmMap(data['info']);
    final game = JmGame.fromJson(info, imageHost: _imageHost);
    if (game.id.isEmpty) throw const JmApiException('游戏信息为空');
    return game;
  }

  Future<JmNovelPage> getNovels({
    int page = 1,
    String filter = '',
    String query = '',
    String order = '',
    String time = '',
  }) async {
    final params = <String, dynamic>{'page': page};
    if (filter.trim().isNotEmpty) params['filter'] = filter.trim();
    if (query.trim().isNotEmpty) params['search_query'] = query.trim();
    if (order.trim().isNotEmpty) params['o'] = order.trim();
    if (time.trim().isNotEmpty) params['t'] = time.trim();
    final data = await _request<Map<String, dynamic>>('/novels', query: params);
    final raw = jmList(data['list'] ?? data['items'] ?? data['value']);
    return JmNovelPage(
      items: raw
          .map(
            (item) =>
                JmNovelSummary.fromJson(jmMap(item), imageHost: _imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      total: jmInt(data['total'], raw.length),
      page: page,
    );
  }

  Future<JmNovelDetail> getNovel(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/novel',
      query: {'nid': id},
    );
    final novel = JmNovelDetail.fromJson(data, imageHost: _imageHost);
    if (novel.id.isEmpty) throw const JmApiException('小说信息为空');
    return novel;
  }

  Future<JmNovelPage> searchNovels(String query, {int page = 1}) async {
    final data = await _request<Map<String, dynamic>>(
      '/search_novels',
      query: {'search_query': query.trim(), 'page': page},
    );
    final raw = jmList(data['list'] ?? data['items'] ?? data['value']);
    return JmNovelPage(
      items: raw
          .map(
            (item) =>
                JmNovelSummary.fromJson(jmMap(item), imageHost: _imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      total: jmInt(data['total'], raw.length),
      page: page,
    );
  }

  Future<JmNovelFavoritesPage> getNovelFavorites({
    int page = 1,
    String folderId = '0',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/novel_favorites',
      query: {'page': page, 'folder_id': folderId, 'o': 'mr'},
    );
    return JmNovelFavoritesPage.fromJson(
      data,
      page: page,
      imageHost: _imageHost,
    );
  }

  Future<JmFavoriteResult> toggleNovelFavorite(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/novel_favorites',
      form: {'nid': id},
      post: true,
      allowRouteFallback: false,
    );
    return JmFavoriteResult.fromJson(data);
  }

  Future<JmFavoriteResult> editNovelFavoriteFolder({
    required String type,
    required String folderName,
    String folderId = '',
    String novelId = '',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/novel_favorites_folder',
      form: {
        'type': type,
        'folder_id': folderId,
        'folder_name': folderName.trim(),
        'nid': novelId,
      },
      post: true,
      allowRouteFallback: false,
    );
    return JmFavoriteResult.fromJson(data);
  }

  Future<JmNovelChapterContent> getNovelChapter({
    required String novelId,
    required String chapterId,
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/novelchapters',
      query: {'nid': novelId, 'ncid': chapterId},
    );
    final content = JmNovelChapterContent.fromJson(data);
    if (content.id.isEmpty && content.plainText.isEmpty) {
      throw const JmApiException('小说章节为空');
    }
    return content;
  }

  Future<JmBonusPage> getBonuses({int page = 1}) async {
    final data = await _request<Map<String, dynamic>>(
      '/bonus',
      query: {'page': page},
    );
    final raw = jmList(data['list'] ?? data['items'] ?? data['value']);
    return JmBonusPage(
      items: raw
          .map((item) => JmBonus.fromJson(jmMap(item), imageHost: _imageHost))
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      total: jmInt(data['total'], raw.length),
      page: jmInt(data['page'], page),
    );
  }

  Future<JmBonusDetail> getBonus(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/bonus_detail',
      query: {'id': id},
    );
    return JmBonusDetail.fromJson(data, imageHost: _imageHost);
  }

  Future<JmBonusDrawResult> drawBonus({
    required String id,
    required int times,
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/bonus_draw',
      query: {'id': id, 'times': times},
      allowRouteFallback: false,
      maxAttempts: 1,
    );
    return JmBonusDrawResult.fromJson(data);
  }

  Future<JmTagBlockSetting> getTagBlockSetting() async {
    final data = await _request<Map<String, dynamic>>(
      '/tag_block',
      query: {'action': 'form'},
    );
    return JmTagBlockSetting.fromJson(data);
  }

  Future<JmFavoriteResult> updateTagBlockSetting({
    required List<String> tags,
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/tag_block',
      jsonBody: {'tags': tags},
      post: true,
      allowRouteFallback: false,
      maxAttempts: 1,
    );
    return JmFavoriteResult.fromJson(data);
  }

  Future<List<JmFavoriteFolder>> getFavoriteFolders() async {
    final data = await _request<Map<String, dynamic>>(
      '/favorite',
      query: {'page': 1, 'folder_id': '0', 'o': 'mr'},
    );
    return jmList(data['folder_list'] ?? data['folders'])
        .map((item) => JmFavoriteFolder.fromJson(jmMap(item)))
        .where((item) => item.name.isNotEmpty)
        .toList(growable: false);
  }

  Future<JmTaskPage> getTasks({
    String type = 'title',
    String filter = 'my',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/tasks',
      query: {'type': type, if (filter.isNotEmpty) 'filter': filter},
    );
    return JmTaskPage.fromJson(data);
  }

  Future<JmFavoriteResult> purchaseTaskItem({required String taskId}) async {
    final data = await _request<Map<String, dynamic>>(
      '/coin',
      form: {'uid': user?.uid ?? '', 'task_id': taskId},
      post: true,
      allowRouteFallback: false,
      maxAttempts: 1,
    );
    return JmFavoriteResult.fromJson(data);
  }

  Future<JmFavoriteResult> changeTaskSelection({
    required String type,
    required String taskId,
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/tasks',
      form: {'type': type, 'uid': user?.uid ?? '', 'task_id': taskId},
      post: true,
      allowRouteFallback: false,
      maxAttempts: 1,
    );
    return JmFavoriteResult.fromJson(data);
  }

  String assetUrl(String value) => jmResolveAssetUrl(
    value,
    _settings.imageHost.isNotEmpty ? _settings.imageHost : _baseUrl,
  );

  Future<JmDownloadInfo> getAlbumDownload(String id) async {
    final data = await _request<Map<String, dynamic>>(
      '/album_download_2',
      query: {'id': id},
      allowRouteFallback: false,
    );
    return JmDownloadInfo.fromJson(data);
  }

  Future<String> postComment({
    required String content,
    String albumId = '',
    String novelId = '',
    String replyTo = '',
  }) async {
    final form = <String, dynamic>{'comment': content.trim()};
    if (albumId.isNotEmpty) form['aid'] = albumId;
    if (novelId.isNotEmpty) form['nid'] = novelId;
    if (replyTo.isNotEmpty) form['comment_id'] = replyTo;
    final data = await _request<Map<String, dynamic>>(
      '/comment',
      form: form,
      post: true,
      allowRouteFallback: false,
    );
    return jmText(data['msg'] ?? data['message'] ?? data['value'], '评论已发送');
  }

  Future<JmFavoriteResult> deleteComment({
    required String commentId,
    String albumId = '',
    String novelId = '',
    String bookId = '',
  }) async {
    final data = await _request<Map<String, dynamic>>(
      '/comment_delete',
      form: {
        'comment_id': commentId,
        'aid': albumId,
        'bid': bookId,
        'nid': novelId,
      },
      post: true,
      allowRouteFallback: false,
    );
    return JmFavoriteResult.fromJson(data);
  }

  String coverFor(String id) => jmCoverUrl(_imageHost, id);
}
