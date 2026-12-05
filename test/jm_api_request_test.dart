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

  test('creator endpoints preserve creator filters and ids', () async {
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
                'data': {
                  'status': 200,
                  'data': {'content': <dynamic>[], 'total': '0'},
                },
              },
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api.setRouteHost('api.example.test');

    await api.getCreatorAuthors(page: 2);
    final authors = requests.last.uri.queryParameters;
    expect(requests.last.uri.path, endsWith('/creator_author'));
    expect(authors['page'], '2');

    await api.getCreatorWorks(page: 3, language: '原文', source: 'patreon');
    final works = requests.last.uri.queryParameters;
    expect(requests.last.uri.path, endsWith('/creator_work'));
    expect(works['page'], '3');
    expect(works['language'], '原文');
    expect(works['source'], 'patreon');

    await api.getCreatorProfile(creatorId: '7118', source: 'patreon');
    final profile = requests.last.uri.queryParameters;
    expect(requests.last.uri.path, endsWith('/creator_author_work'));
    expect(profile['id'], '7118');
    expect(profile['source'], 'patreon');

    await api.getCreatorWorkInfo(workId: '1100557');
    final info = requests.last.uri.queryParameters;
    expect(requests.last.uri.path, endsWith('/creator_work_info'));
    expect(info['id'], '1100557');

    await api.getCreatorWorkDetail(workId: '1100557');
    final detail = requests.last.uri.queryParameters;
    expect(requests.last.uri.path, endsWith('/creator_work_info_detail'));
    expect(detail['id'], '1100557');
  });
}
