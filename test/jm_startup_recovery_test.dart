import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/app.dart';
import 'package:jmora/jm/models/jm_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StartupApi extends JmApi {
  static const route = JmRoute(host: 'www.cdngwc.net', name: '测试线路');
  final pending = <Completer<List<JmRoute>>>[];
  final requestTokens = <CancelToken?>[];

  @override
  Future<List<JmRoute>> discoverRoutes({CancelToken? cancelToken}) {
    requestTokens.add(cancelToken);
    final response = Completer<List<JmRoute>>();
    pending.add(response);
    return response.future;
  }

  @override
  Future<List<JmRoute>> probeRoutes({
    bool exhaustive = false,
    CancelToken? cancelToken,
  }) async => [route];

  @override
  Future<JmAppSettings> loadSettings({
    bool probeRoutesFirst = true,
    CancelToken? cancelToken,
  }) async => JmAppSettings.empty();

  @override
  Future<List<JmPromoteSection>> getPromote() async => [];

  @override
  Future<JmPagedComics> getLatest(int page) async =>
      JmPagedComics(items: [], total: 0, page: page);
}

class _WaitingManifestAdapter implements HttpClientAdapter {
  final started = Completer<void>();
  final cancelled = Completer<void>();
  int requests = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests++;
    started.complete();
    await cancelFuture!;
    cancelled.complete();
    throw DioException(requestOptions: options, type: DioExceptionType.cancel);
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _start(WidgetTester tester, _StartupApi api) async {
  await tester.binding.setSurfaceSize(const Size(320, 700));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(JmAppBootstrap(preferences: preferences, api: api));
  await tester.pump();
}

void main() {
  test(
    'cancelled startup stops the transport and does not try another manifest',
    () async {
      final adapter = _WaitingManifestAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));
      final api = JmApi(publicDio: dio);
      final token = CancelToken();

      final discover = expectLater(
        api.discoverRoutes(cancelToken: token),
        throwsA(
          isA<DioException>().having(
            (error) => error.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      await adapter.started.future;
      token.cancel();
      await adapter.cancelled.future;
      await discover;
      expect(adapter.requests, 1);
      expect(api.routes, isEmpty);
    },
  );

  testWidgets('stalled startup offers a retry and can recover', (tester) async {
    final api = _StartupApi();
    await _start(tester, api);
    expect(find.text('正在准备线路与内容'), findsOneWidget);
    expect(find.text('重新连接'), findsNothing);

    await tester.pump(const Duration(seconds: 15));
    await tester.pump();
    await tester.tap(find.text('重新连接'));
    await tester.pump();
    expect(api.pending, hasLength(2));
    expect(api.requestTokens[0]!.isCancelled, isTrue);
    expect(api.requestTokens[1]!.isCancelled, isFalse);
    expect(find.text('连接比平时久'), findsNothing);

    api.pending[1].complete([_StartupApi.route]);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('jm-root-pages')), findsOneWidget);

    api.pending[0].completeError(const JmApiException('旧请求失败'));
    await tester.pump();
    expect(find.text('线路还没有连上'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('slow startup can finish without using the retry', (
    tester,
  ) async {
    final api = _StartupApi();
    await _start(tester, api);
    await tester.pump(const Duration(seconds: 15));
    await tester.pump();
    expect(find.text('连接比平时久'), findsOneWidget);
    expect(api.pending, hasLength(1));
    expect(api.requestTokens.single!.isCancelled, isFalse);

    api.pending.single.complete([_StartupApi.route]);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('jm-root-pages')), findsOneWidget);
    expect(find.text('重新连接'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });
}
