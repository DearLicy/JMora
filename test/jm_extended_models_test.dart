import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/models/jm_extended_models.dart';

void main() {
  test('HTML helper strips tags and decodes entities', () {
    expect(
      jmPlainHtml('<p>Hello&nbsp;world &amp; all</p><br/>Next&hellip;'),
      'Hello world & all\n\nNext…',
    );
  });

  test('weekly catalog and comic page parse live shapes', () {
    final catalog = JmWeeklyCatalog.fromJson({
      'categories': [
        {'id': '269', 'title': '', 'time': '2026第268期'},
      ],
      'type': [
        {'id': 'manga', 'title': '日漫'},
      ],
    });
    expect(catalog.categories.single.title, '2026第268期');
    expect(catalog.types.single.id, 'manga');
  });

  test('blog parses category, cover and metrics', () {
    final blog = JmBlog.fromJson({
      'id': '2230',
      'title': 'JM Plus 正式登場',
      'username': '18comicART',
      'user_photo': '520620.jpg',
      'photo': '/static/resources/images/banner.png',
      'category': {'name': '紳夜食堂'},
      'tags': ['活动'],
      'content': '<p>正文&nbsp;内容</p>',
      'date': '2026-12-04',
      'total_views': '651',
      'total_comments': '2',
      'total_likes': '3',
    }, imageHost: 'https://img.example');
    expect(blog.title, 'JM Plus 正式登場');
    expect(blog.category, '紳夜食堂');
    expect(
      blog.cover,
      'https://img.example/static/resources/images/banner.png',
    );
    expect(blog.plainContent, '正文 内容');
  });

  test('forum parses spoiler and level metadata', () {
    final post = JmForumPost.fromJson({
      'CID': '11411405',
      'username': 'akagitie',
      'likes': '4',
      'addtime': 'Dec 05, 2026',
      'content': '<div>剧透内容</div>',
      'spoiler': '1',
      'expinfo': {'level_name': '敬畏的寂靜', 'level': 9},
    });
    expect(post.id, '11411405');
    expect(post.levelName, '敬畏的寂靜');
    expect(post.spoiler, isTrue);
    expect(post.plainContent, '剧透内容');
  });

  test('forum parses nested replies and reply metadata', () {
    final post = JmForumPost.fromJson({
      'CID': '11411405',
      'username': '楼主',
      'content': '<p>主评论</p>',
      'replys': [
        {
          'CID': '11411406',
          'UID': 'user-2',
          'nickname': '回复者',
          'photo': 'users/reply.gif',
          'content': '<p>回复内容</p>',
          'addtime': '刚刚',
          'expinfo': {'level': '3', 'level_name': 'Lv.3'},
        },
      ],
    }, imageHost: 'https://img.example');

    expect(post.replies, hasLength(1));
    expect(post.replies.single.id, '11411406');
    expect(post.replies.single.author, '回复者');
    expect(post.replies.single.plainContent, '回复内容');
    expect(post.replies.single.avatar, 'https://img.example/users/reply.gif');
    expect(post.replies.single.levelName, 'Lv.3');
    expect(post.replies.single.uid, 'user-2');
  });

  test('game catalog parses categories and hot games', () {
    final catalog = JmGameCatalog.fromJson(
      {
        'games_total': '262',
        'categories': [
          {'name': '所有遊戲', 'slug': ''},
          {'name': '18+', 'slug': '18plus'},
        ],
        'games': [
          {
            'gid': '1724',
            'title': 'AI風月',
            'description': '<p>介紹</p>',
            'photo': '/static/game.gif',
            'link': 'https://example.com/game',
            'link_title': '立即遊玩',
            'type': ['PC', 'H5'],
            'categories': {'slug_name': '18+', 'game_type_name': '角色扮演'},
            'total_clicks': '2454982',
            'update_at': '1796278079',
          },
        ],
        'hot_games': [],
      },
      page: 1,
      imageHost: 'https://img.example',
    );
    expect(catalog.total, 262);
    expect(catalog.categories.last.slug, '18plus');
    expect(catalog.items.single.cover, 'https://img.example/static/game.gif');
    expect(catalog.items.single.categoryType, '角色扮演');
  });

  test('novel detail and chapter content parse', () {
    final detail = JmNovelDetail.fromJson({
      'id': 102,
      'name': '小说标题',
      'author': '作者',
      'image': '/media/novels/102_tmb.jpg',
      'description': '<p>简介</p>',
      'tags': ['校园'],
      'total_views': '16649',
      'likes': '143',
      'comment_total': '9',
      'is_favorite': true,
      'liked': '1',
      'serial_status': 'Ongoing',
      'series': [
        {'NCID': '2153', 'title': '序章', 'sort': '0', 'purchased': true},
      ],
    }, imageHost: 'https://img.example');
    expect(detail.id, '102');
    expect(detail.chapters.single.id, '2153');
    expect(detail.plainDescription, '简介');
    expect(detail.isFavorite, isTrue);
    expect(detail.liked, isTrue);
    expect(detail.commentCount, 9);

    final chapter = JmNovelChapterContent.fromJson({
      'ncid': 2153,
      'nid': 102,
      'title': '序章',
      'content': '<p>第一段</p><p>第二段</p>',
    });
    expect(chapter.plainText, '第一段\n第二段');
  });

  test('novel favorites parse items, folders and total', () {
    final page = JmNovelFavoritesPage.fromJson(
      {
        'total': '1',
        'count': '2',
        'folder_list': [
          {'folder_id': '12', 'name': '剧情小说', 'count': '2'},
        ],
        'list': [
          {
            'id': '102',
            'name': '收藏小说',
            'author': '作者',
            'image': '/media/novels/102_tmb.jpg',
            'tags': ['校园'],
          },
          {'NID': '103', 'name': '第二本小说'},
        ],
      },
      page: 1,
      imageHost: 'https://img.example',
    );

    expect(page.total, 2);
    expect(page.items.map((item) => item.id), ['102', '103']);
    expect(
      page.items.first.cover,
      'https://img.example/media/novels/102_tmb.jpg',
    );
    expect(page.folders.single.id, '12');
    expect(page.folders.single.name, '剧情小说');
    expect(page.folders.single.count, 2);
  });

  test('bonus and task parse progress fields', () {
    final bonus = JmBonus.fromJson({
      'BCID': '300',
      'name': '放置傳說-十二月',
      'content': '四星招喚石x10',
      'num': '800',
      'remain': '651',
      'draw': '200',
      'draws': '1800',
    });
    expect(bonus.claimed, 149);
    expect(bonus.progress, closeTo(149 / 800, 0.0001));

    final title = JmTaskItem.fromJson({
      'id': '65',
      'name': '等級3',
      'type': 'title',
      'content': '呢喃的歌聲',
      'done': true,
    });
    expect(title.name, '等級3');
    expect(title.content, '呢喃的歌聲');
    expect(title.canSelect, isTrue);
    expect(title.rewardLabel, isEmpty);

    final badge = JmTaskItem.fromJson({
      'id': '81',
      'name': '史萊姆王',
      'type': 'badge',
      'content': '/static/resources/images/dragon_1.png',
      'coin': '400',
      'done': false,
    });
    expect(badge.isBadge, isTrue);
    expect(badge.coin, 400);
    expect(badge.canSelect, isFalse);
    expect(badge.rewardLabel, '400 JCoin');

    final task = JmTaskItem.fromJson({
      'id': '69',
      'name': '每日廣告點擊',
      'type': 'coin',
      'content': '5',
      'count': '2',
      'percent': 33,
      'done': true,
      'rule_data': {'unique': '2', 'value': 6},
    });
    expect(task.current, 2);
    expect(task.target, 6);
    expect(task.progress, closeTo(0.33, 0.0001));
    expect(task.completed, isFalse);
    expect(task.rewardLabel, '+5 JCoin');

    final draw = JmBonusDrawResult.fromJson({
      'serials': [
        {'code': 'JM-ABC-123'},
        'JM-DEF-456',
      ],
      'coin': 800,
      'sold': 12,
      'remain': 88,
      'record_id': 'record-9',
      'draw_time': '2026-12-05 17:00:00',
    });
    expect(draw.serials, ['JM-ABC-123', 'JM-DEF-456']);
    expect(draw.coin, 800);
    expect(draw.remain, 88);
    expect(draw.recordId, 'record-9');

    final tagBlock = JmTagBlockSetting.fromJson({
      'editable': 1,
      'unlocked': 1,
      'level': 8,
      'level_ok': 1,
      'last_confirm_at': '2026-12-01 12:00:00',
      'confirm_next_preview': '2026-12-02 12:00:00',
      'saved_tags': ['同人'],
      'tag_list': [
        {'tag': '同人', 'blocked': true},
        {'tag': '短篇', 'blocked': false},
      ],
    });
    expect(tagBlock.canEdit, isTrue);
    expect(tagBlock.savedTags, ['同人']);
    expect(tagBlock.tagList.where((item) => item.blocked).single.tag, '同人');
  });
}
