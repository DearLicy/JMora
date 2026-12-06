import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/models/jm_models.dart';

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

  test('blog endpoints preserve page and article id', () async {
    final requests = <RequestOptions>[];
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          final path = options.uri.path;
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              statusCode: 200,
              data: {
                'code': 200,
                'data': path.endsWith('/blogs')
                    ? {'list': <dynamic>[], 'count': 0}
                    : {'title': '测试专栏', 'content': '<p>正文</p>'},
              },
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api.setRouteHost('api.example.test');

    await api.getBlogs(page: 3);
    expect(requests.last.uri.path, endsWith('/blogs'));
    expect(requests.last.uri.queryParameters['page'], '3');

    final blog = await api.getBlog('2230');
    expect(requests.last.uri.path, endsWith('/blog'));
    expect(requests.last.uri.queryParameters['id'], '2230');
    expect(blog.id, '2230');
    expect(blog.plainContent, '正文');
  });

  test('comic favorite folder edits match the APP form contract', () async {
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
                'data': {'status': 'ok', 'type': 'move', 'msg': '已移动'},
              },
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api.setRouteHost('api.example.test');

    final result = await api.editFavoriteFolder(
      type: 'move',
      folderId: 'folder-1',
      folderName: '剧情收藏',
      albumId: '123456',
    );
    final form = requests.last.data! as FormData;
    final fields = Map<String, String>.fromEntries(form.fields);
    expect(requests.last.uri.path, endsWith('/favorite_folder'));
    expect(fields['type'], 'move');
    expect(fields['folder_id'], 'folder-1');
    expect(fields['folder_name'], '剧情收藏');
    expect(fields['aid'], '123456');
    expect(result.success, isTrue);
    expect(result.message, '已移动');
  });

  test('comment deletion preserves comment and content context', () async {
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
                'data': {'status': 'ok', 'msg': '评论已删除'},
              },
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api.setRouteHost('api.example.test');

    final result = await api.deleteComment(
      commentId: 'comment-42',
      albumId: 'comic-7',
      novelId: 'novel-9',
    );
    final form = requests.last.data! as FormData;
    final fields = Map<String, String>.fromEntries(form.fields);
    expect(requests.last.uri.path, endsWith('/comment_delete'));
    expect(fields['comment_id'], 'comment-42');
    expect(fields['aid'], 'comic-7');
    expect(fields['nid'], 'novel-9');
    expect(result.success, isTrue);
    expect(result.message, '评论已删除');
  });

  test('badge purchase sends uid and task id to coin endpoint', () async {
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
                'data': {'status': 'ok', 'msg': '徽章购买成功'},
              },
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api
      ..setRouteHost('api.example.test')
      ..user = const JmUser(
        uid: 'u-7',
        username: 'tester',
        email: '',
        photo: '',
        coin: 0,
        level: 1,
        levelName: 'Lv.1',
        exp: 0,
        nextLevelExp: 10,
        expPercent: 0,
        favorites: 0,
        favoriteLimit: 0,
        adFree: false,
        badges: [],
        session: '',
        token: '',
      );

    final result = await api.purchaseTaskItem(taskId: 'task-9');
    final form = requests.last.data! as FormData;
    final fields = Map<String, String>.fromEntries(form.fields);
    expect(requests.last.uri.path, endsWith('/coin'));
    expect(fields['uid'], 'u-7');
    expect(fields['task_id'], 'task-9');
    expect(result.success, isTrue);
    expect(result.message, '徽章购买成功');
  });

  test('task list sends type and filter query parameters', () async {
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
                  'status': 'ok',
                  'msg': '',
                  'list': [
                    {
                      'id': '81',
                      'name': '史萊姆王',
                      'type': 'badge',
                      'content': '/static/resources/images/dragon_1.png',
                      'coin': '400',
                      'done': false,
                    },
                  ],
                },
              },
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api.setRouteHost('api.example.test');

    final page = await api.getTasks(type: 'badge', filter: 'all');
    expect(requests.last.method, 'GET');
    expect(requests.last.uri.path, endsWith('/tasks'));
    expect(requests.last.uri.queryParameters['type'], 'badge');
    expect(requests.last.uri.queryParameters['filter'], 'all');
    expect(page.items.single.name, '史萊姆王');
    expect(page.items.single.coin, 400);
    expect(page.items.single.done, isFalse);
  });

  test('task title selection posts task endpoint context', () async {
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
                'data': {'status': 'ok', 'msg': '称号已更新'},
              },
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api
      ..setRouteHost('api.example.test')
      ..user = const JmUser(
        uid: 'u-7',
        username: 'tester',
        email: '',
        photo: '',
        coin: 0,
        level: 1,
        levelName: 'Lv.1',
        exp: 0,
        nextLevelExp: 10,
        expPercent: 0,
        favorites: 0,
        favoriteLimit: 0,
        adFree: false,
        badges: [],
        session: '',
        token: '',
      );

    final result = await api.changeTaskSelection(
      type: 'title',
      taskId: 'title-9',
    );
    final form = requests.last.data! as FormData;
    final fields = Map<String, String>.fromEntries(form.fields);
    expect(requests.last.uri.path, endsWith('/tasks'));
    expect(fields['type'], 'title');
    expect(fields['uid'], 'u-7');
    expect(fields['task_id'], 'title-9');
    expect(result.success, isTrue);
    expect(result.message, '称号已更新');
  });

  test('bonus draw uses GET with id and times', () async {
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
                  'status': 'ok',
                  'serials': [
                    {'code': 'JM-ABC-123'},
                    {'code': 'JM-DEF-456'},
                  ],
                  'coin': 800,
                  'sold': 12,
                  'remain': 88,
                  'record_id': 'record-9',
                  'draw_time': '2026-12-05 17:00:00',
                },
              },
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api.setRouteHost('api.example.test');

    final result = await api.drawBonus(id: 'bonus-7', times: 10);
    expect(requests.last.method, 'GET');
    expect(requests.last.uri.path, endsWith('/bonus_draw'));
    expect(requests.last.uri.queryParameters['id'], 'bonus-7');
    expect(requests.last.uri.queryParameters['times'], '10');
    expect(result.serials, ['JM-ABC-123', 'JM-DEF-456']);
    expect(result.coin, 800);
    expect(result.remain, 88);
  });

  test('bonus draw is not retried after a failed request', () async {
    var requests = 0;
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests++;
          handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              error: 'offline',
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api.setRouteHost('api.example.test');

    await expectLater(
      api.drawBonus(id: 'bonus-7', times: 1),
      throwsA(isA<JmApiException>()),
    );
    expect(requests, 1);
  });

  test('tag block reads form state and posts JSON tags', () async {
    final requests = <RequestOptions>[];
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          final isPost = options.method == 'POST';
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              statusCode: 200,
              data: isPost
                  ? {
                      'code': 200,
                      'data': {'status': 'ok', 'msg': '设置成功'},
                    }
                  : {
                      'code': 200,
                      'data': {
                        'editable': 1,
                        'unlocked': 1,
                        'level': 8,
                        'level_ok': 1,
                        'last_confirm_at': '2026-12-01 12:00:00',
                        'next_editable_at': '2026-12-02 12:00:00',
                        'confirm_next_preview': '2026-12-02 12:00:00',
                        'saved_tags': ['同人'],
                        'tag_list': [
                          {'tag': '同人', 'blocked': true},
                          {'tag': '短篇', 'blocked': false},
                        ],
                      },
                    },
            ),
          );
        },
      ),
    );
    final api = JmApi(dio: dio, publicDio: dio);
    api.setRouteHost('api.example.test');

    final setting = await api.getTagBlockSetting();
    expect(requests.last.method, 'GET');
    expect(requests.last.uri.path, endsWith('/tag_block'));
    expect(requests.last.uri.queryParameters['action'], 'form');
    expect(setting.canEdit, isTrue);
    expect(setting.savedTags, ['同人']);
    expect(setting.tagList.map((item) => item.tag), ['同人', '短篇']);

    final result = await api.updateTagBlockSetting(tags: ['同人', '短篇']);
    expect(requests.last.method, 'POST');
    expect(requests.last.uri.path, endsWith('/tag_block'));
    expect(requests.last.data, {
      'tags': ['同人', '短篇'],
    });
    expect(result.success, isTrue);
    expect(result.message, '设置成功');
  });
}
