import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/api/jm_api.dart';

void main() {
  test(
    'novel sort and search time filters survive request construction',
    () async {
      final requests = <RequestOptions>[];
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'code': 200,
                  'data': {'list': <dynamic>[], 'total': 0},
                },
              ),
            );
          },
        ),
      );
      final api = JmApi(dio: dio, publicDio: dio);
      api.setRouteHost('api.example.test');

      await api.getNovels(page: 2, order: 'mv', time: 'w');
      final novelQuery = requests.last.uri.queryParameters;
      expect(novelQuery['page'], '2');
      expect(novelQuery['o'], 'mv');
      expect(novelQuery['t'], 'w');
      expect(novelQuery['_'], isNotEmpty);

      await api.search('测试', 1, order: 'tf', time: 'm');
      final searchQuery = requests.last.uri.queryParameters;
      expect(searchQuery['o'], 'tf');
      expect(searchQuery['t'], 'm');
      expect(searchQuery['_'], isNotEmpty);
    },
  );
}
