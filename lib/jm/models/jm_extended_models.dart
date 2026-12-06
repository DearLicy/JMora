import 'dart:convert';

import 'jm_models.dart';

String jmResolveAssetUrl(String value, String imageHost) {
  final text = value.trim();
  if (text.isEmpty) return '';
  if (text.startsWith('http://') || text.startsWith('https://')) return text;
  final host = imageHost.replaceAll(RegExp(r'/+$'), '');
  if (host.isEmpty) return text;
  return '$host/${text.replaceFirst(RegExp(r'^/+'), '')}';
}

String jmPlainHtml(dynamic value) {
  var text = jmText(value)
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</div\s*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), ' ');
  const entities = <String, String>{
    '&nbsp;': ' ',
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&#39;': "'",
    '&apos;': "'",
    '&yen;': '¥',
    '&hellip;': '…',
    '&mdash;': '—',
    '&bull;': '•',
    '&rarr;': '→',
    '&zwj;': '',
  };
  for (final entry in entities.entries) {
    text = text.replaceAll(entry.key, entry.value);
  }
  text = text.replaceAllMapped(RegExp(r'&#(x?[0-9a-fA-F]+);'), (match) {
    final raw = match.group(1)!;
    final radix = raw.startsWith('x') || raw.startsWith('X') ? 16 : 10;
    final digits = radix == 16 ? raw.substring(1) : raw;
    final value = int.tryParse(digits, radix: radix);
    return value == null ? match.group(0)! : String.fromCharCode(value);
  });
  return text
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n[ \t]+'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

class JmWeeklyCategory {
  const JmWeeklyCategory({required this.id, required this.title});

  final String id;
  final String title;

  factory JmWeeklyCategory.fromJson(Map<String, dynamic> json) {
    return JmWeeklyCategory(
      id: jmText(json['id']),
      title: jmText(json['time'] ?? json['title']),
    );
  }
}

class JmWeeklyType {
  const JmWeeklyType({required this.id, required this.title});

  final String id;
  final String title;

  factory JmWeeklyType.fromJson(Map<String, dynamic> json) {
    return JmWeeklyType(
      id: jmText(json['id']),
      title: jmText(json['title'], '全部'),
    );
  }
}

class JmWeeklyCatalog {
  const JmWeeklyCatalog({required this.categories, required this.types});

  final List<JmWeeklyCategory> categories;
  final List<JmWeeklyType> types;

  factory JmWeeklyCatalog.fromJson(Map<String, dynamic> json) {
    return JmWeeklyCatalog(
      categories: jmList(json['categories'])
          .map((item) => JmWeeklyCategory.fromJson(jmMap(item)))
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      types: jmList(json['type'])
          .map((item) => JmWeeklyType.fromJson(jmMap(item)))
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
    );
  }
}

class JmBlog {
  const JmBlog({
    required this.id,
    required this.title,
    required this.author,
    required this.avatar,
    required this.cover,
    required this.category,
    required this.tags,
    required this.contentHtml,
    required this.date,
    required this.views,
    required this.comments,
    required this.likes,
  });

  final String id;
  final String title;
  final String author;
  final String avatar;
  final String cover;
  final String category;
  final List<String> tags;
  final String contentHtml;
  final String date;
  final int views;
  final int comments;
  final int likes;

  String get plainContent => jmPlainHtml(contentHtml);
  String get excerpt {
    final text = plainContent;
    if (text.length <= 120) return text;
    return '${text.substring(0, 120)}…';
  }

  JmBlog copyWith({
    String? id,
    String? title,
    String? author,
    String? avatar,
    String? cover,
    String? category,
    List<String>? tags,
    String? contentHtml,
    String? date,
    int? views,
    int? comments,
    int? likes,
  }) {
    return JmBlog(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      avatar: avatar ?? this.avatar,
      cover: cover ?? this.cover,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      contentHtml: contentHtml ?? this.contentHtml,
      date: date ?? this.date,
      views: views ?? this.views,
      comments: comments ?? this.comments,
      likes: likes ?? this.likes,
    );
  }

  factory JmBlog.fromJson(Map<String, dynamic> json, {String imageHost = ''}) {
    final category = jmMap(json['category']);
    return JmBlog(
      id: jmText(json['id']),
      title: jmText(json['title'], 'JM 专栏'),
      author: jmText(json['nickname'] ?? json['username'], 'JM'),
      avatar: jmResolveAssetUrl(
        jmText(json['user_photo'] ?? json['photo']),
        imageHost,
      ),
      cover: jmResolveAssetUrl(jmText(json['photo']), imageHost),
      category: jmText(category['name'] ?? category['slug']),
      tags: jmStringList(json['tags']),
      contentHtml: jmText(json['content']),
      date: jmText(json['date']),
      views: jmInt(json['total_views']),
      comments: jmInt(json['total_comments']),
      likes: jmInt(json['total_likes']),
    );
  }
}

class JmBlogPage {
  const JmBlogPage({
    required this.items,
    required this.total,
    required this.page,
  });

  final List<JmBlog> items;
  final int total;
  final int page;
}

class JmForumReply {
  const JmForumReply({
    required this.id,
    required this.author,
    required this.avatar,
    required this.contentHtml,
    required this.date,
    required this.level,
    required this.levelName,
    this.uid = '',
  });

  final String id;
  final String author;
  final String avatar;
  final String contentHtml;
  final String date;
  final int level;
  final String levelName;
  final String uid;

  String get plainContent => jmPlainHtml(contentHtml);

  factory JmForumReply.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    final exp = jmMap(json['expinfo']);
    return JmForumReply(
      id: jmText(json['CID'] ?? json['id']),
      author: jmText(json['nickname'] ?? json['username'], 'JM 用户'),
      avatar: jmResolveAssetUrl(jmText(json['photo']), imageHost),
      contentHtml: jmText(json['content']),
      date: jmText(json['addtime'] ?? json['date']),
      level: jmInt(exp['level']),
      levelName: jmText(exp['level_name']),
      uid: jmText(json['UID'] ?? json['uid']),
    );
  }
}

class JmForumPost {
  const JmForumPost({
    required this.id,
    required this.author,
    required this.avatar,
    required this.contentHtml,
    required this.date,
    required this.likes,
    required this.levelName,
    required this.spoiler,
    this.replies = const [],
    this.uid = '',
  });

  final String id;
  final String author;
  final String avatar;
  final String contentHtml;
  final String date;
  final int likes;
  final String levelName;
  final bool spoiler;
  final List<JmForumReply> replies;
  final String uid;

  String get plainContent => jmPlainHtml(contentHtml);

  factory JmForumPost.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    final exp = jmMap(json['expinfo']);
    return JmForumPost(
      id: jmText(json['CID'] ?? json['id']),
      author: jmText(json['nickname'] ?? json['username'], 'JM 用户'),
      avatar: jmResolveAssetUrl(jmText(json['photo']), imageHost),
      contentHtml: jmText(json['content']),
      date: jmText(json['addtime'] ?? json['date']),
      likes: jmInt(json['likes']),
      levelName: jmText(exp['level_name']),
      spoiler: jmBool(json['spoiler']) || jmText(json['spoiler']) == '1',
      uid: jmText(json['UID'] ?? json['uid']),
      replies: jmList(json['replys'] ?? json['replies'])
          .map(
            (item) => JmForumReply.fromJson(jmMap(item), imageHost: imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
    );
  }
}

class JmForumPage {
  const JmForumPage({
    required this.items,
    required this.total,
    required this.page,
  });

  final List<JmForumPost> items;
  final int total;
  final int page;
}

class JmGameCategory {
  const JmGameCategory({required this.name, required this.slug});

  final String name;
  final String slug;

  factory JmGameCategory.fromJson(Map<String, dynamic> json) {
    return JmGameCategory(
      name: jmText(json['name'], '全部'),
      slug: jmText(json['slug']),
    );
  }
}

class JmGame {
  const JmGame({
    required this.id,
    required this.title,
    required this.description,
    required this.cover,
    required this.link,
    required this.linkTitle,
    required this.platforms,
    required this.category,
    required this.categoryType,
    required this.clicks,
    required this.updateAt,
  });

  final String id;
  final String title;
  final String description;
  final String cover;
  final String link;
  final String linkTitle;
  final List<String> platforms;
  final String category;
  final String categoryType;
  final int clicks;
  final int updateAt;

  String get plainDescription => jmPlainHtml(description);

  factory JmGame.fromJson(Map<String, dynamic> json, {String imageHost = ''}) {
    final categories = jmMap(json['categories']);
    return JmGame(
      id: jmText(json['gid'] ?? json['GID'] ?? json['id']),
      title: jmText(json['title'], 'JM 游戏'),
      description: jmText(json['description']),
      cover: jmResolveAssetUrl(
        jmText(json['photo'] ?? json['image']),
        imageHost,
      ),
      link: jmText(json['link'] ?? json['download_link']),
      linkTitle: jmText(json['link_title'] ?? json['download_title'], '立即游玩'),
      platforms: jmStringList(json['type']),
      category: jmText(categories['slug_name']),
      categoryType: jmText(categories['game_type_name']),
      clicks: jmInt(json['total_clicks']),
      updateAt: jmInt(json['update_at']),
    );
  }
}

class JmGameCatalog {
  const JmGameCatalog({
    required this.items,
    required this.hot,
    required this.categories,
    required this.total,
    required this.page,
  });

  final List<JmGame> items;
  final List<JmGame> hot;
  final List<JmGameCategory> categories;
  final int total;
  final int page;

  factory JmGameCatalog.fromJson(
    Map<String, dynamic> json, {
    required int page,
    String imageHost = '',
  }) {
    List<JmGame> parse(dynamic value) => jmList(value)
        .map((item) => JmGame.fromJson(jmMap(item), imageHost: imageHost))
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
    return JmGameCatalog(
      items: parse(json['games']),
      hot: parse(json['hot_games']),
      categories: jmList(json['categories'])
          .map((item) => JmGameCategory.fromJson(jmMap(item)))
          .toList(growable: false),
      total: jmInt(json['games_total']),
      page: page,
    );
  }
}

class JmNovelSummary {
  const JmNovelSummary({
    required this.id,
    required this.title,
    required this.author,
    required this.cover,
    required this.description,
    required this.tags,
    required this.likes,
    required this.views,
    required this.lastChapterTitle,
    required this.updateAt,
  });

  final String id;
  final String title;
  final String author;
  final String cover;
  final String description;
  final List<String> tags;
  final int likes;
  final int views;
  final String lastChapterTitle;
  final int updateAt;

  String get plainDescription => jmPlainHtml(description);

  factory JmNovelSummary.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    return JmNovelSummary(
      id: jmText(json['id'] ?? json['NID']),
      title: jmText(json['name'] ?? json['title'], 'JM 小说'),
      author: jmText(json['author']),
      cover: jmResolveAssetUrl(
        jmText(json['image'] ?? json['pic_s']),
        imageHost,
      ),
      description: jmText(json['description']),
      tags: jmStringList(json['tags']),
      likes: jmInt(json['likes']),
      views: jmInt(json['total_views']),
      lastChapterTitle: jmText(
        json['last_chapter_title'] ?? json['last_chapter_name'],
      ),
      updateAt: jmInt(json['update_at'] ?? json['chapter_update_at']),
    );
  }
}

class JmNovelPage {
  const JmNovelPage({
    required this.items,
    required this.total,
    required this.page,
  });

  final List<JmNovelSummary> items;
  final int total;
  final int page;
}

class JmNovelFavoritesPage {
  const JmNovelFavoritesPage({
    required this.items,
    required this.folders,
    required this.total,
    required this.page,
  });

  final List<JmNovelSummary> items;
  final List<JmFavoriteFolder> folders;
  final int total;
  final int page;

  factory JmNovelFavoritesPage.fromJson(
    Map<String, dynamic> json, {
    required int page,
    String imageHost = '',
  }) {
    final raw = jmList(json['list'] ?? json['items'] ?? json['value']);
    return JmNovelFavoritesPage(
      items: raw
          .map(
            (item) =>
                JmNovelSummary.fromJson(jmMap(item), imageHost: imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      folders: jmList(json['folder_list'] ?? json['folders'])
          .map((item) => JmFavoriteFolder.fromJson(jmMap(item)))
          .where((folder) => folder.id.isNotEmpty && folder.name.isNotEmpty)
          .toList(growable: false),
      total: jmInt(json['count'] ?? json['total'], raw.length),
      page: jmInt(json['page'], page),
    );
  }
}

class JmNovelChapter {
  const JmNovelChapter({
    required this.id,
    required this.title,
    required this.sort,
    required this.purchased,
    required this.needBuy,
    required this.needLogin,
    required this.isNew,
  });

  final String id;
  final String title;
  final int sort;
  final bool purchased;
  final bool needBuy;
  final bool needLogin;
  final bool isNew;

  factory JmNovelChapter.fromJson(Map<String, dynamic> json) {
    return JmNovelChapter(
      id: jmText(json['NCID'] ?? json['id']),
      title: jmText(json['title'] ?? json['name'], '章节'),
      sort: jmInt(json['sort']),
      purchased: jmBool(json['purchased']),
      needBuy: jmBool(json['is_need_buy_nc']),
      needLogin: jmBool(json['is_need_login']),
      isNew: jmBool(json['new']),
    );
  }

  bool get locked => needLogin || (needBuy && !purchased);
}

class JmNovelDetail {
  const JmNovelDetail({
    required this.id,
    required this.title,
    required this.author,
    required this.cover,
    required this.description,
    required this.tags,
    required this.chapters,
    required this.related,
    required this.views,
    required this.likes,
    required this.commentCount,
    required this.isFavorite,
    required this.liked,
    required this.status,
    required this.updateAt,
  });

  final String id;
  final String title;
  final String author;
  final String cover;
  final String description;
  final List<String> tags;
  final List<JmNovelChapter> chapters;
  final List<JmNovelSummary> related;
  final int views;
  final int likes;
  final int commentCount;
  final bool isFavorite;
  final bool liked;
  final String status;
  final int updateAt;

  String get plainDescription => jmPlainHtml(description);

  factory JmNovelDetail.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    return JmNovelDetail(
      id: jmText(json['id'] ?? json['series_id']),
      title: jmText(json['name'] ?? json['title'], 'JM 小说'),
      author: jmText(json['author']),
      cover: jmResolveAssetUrl(
        jmText(json['image'] ?? json['images'] ?? json['photo']),
        imageHost,
      ),
      description: jmText(json['description']),
      tags: jmStringList(json['tags']),
      chapters: jmList(json['series'])
          .map((item) => JmNovelChapter.fromJson(jmMap(item)))
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      related: jmList(json['related_list'])
          .map(
            (item) =>
                JmNovelSummary.fromJson(jmMap(item), imageHost: imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      views: jmInt(json['total_views']),
      likes: jmInt(json['likes']),
      commentCount: jmInt(json['comment_total']),
      isFavorite: jmBool(json['is_favorite']),
      liked: jmBool(json['liked']),
      status: jmText(json['serial_status']),
      updateAt: jmInt(json['update_time'] ?? json['addtime']),
    );
  }
}

class JmNovelChapterContent {
  const JmNovelChapterContent({
    required this.id,
    required this.novelId,
    required this.title,
    required this.contentHtml,
  });

  final String id;
  final String novelId;
  final String title;
  final String contentHtml;

  String get plainText => jmPlainHtml(contentHtml);

  factory JmNovelChapterContent.fromJson(Map<String, dynamic> json) {
    return JmNovelChapterContent(
      id: jmText(json['ncid'] ?? json['id']),
      novelId: jmText(json['nid']),
      title: jmText(json['title'] ?? json['name'], '章节'),
      contentHtml: jmText(json['content']),
    );
  }
}

class JmBonus {
  const JmBonus({
    required this.id,
    required this.title,
    required this.content,
    required this.image,
    required this.href,
    required this.cost,
    required this.tenCost,
    required this.total,
    required this.remain,
    required this.startAt,
    required this.endAt,
    required this.soldOut,
  });

  final String id;
  final String title;
  final String content;
  final String image;
  final String href;
  final int cost;
  final int tenCost;
  final int total;
  final int remain;
  final String startAt;
  final String endAt;
  final bool soldOut;

  int get claimed => (total - remain).clamp(0, total);
  double get progress => total <= 0 ? 0 : claimed / total;

  factory JmBonus.fromJson(Map<String, dynamic> json, {String imageHost = ''}) {
    final total = jmInt(json['num']);
    final remain = jmInt(json['remain'], total);
    return JmBonus(
      id: jmText(json['BCID'] ?? json['id']),
      title: jmText(json['name'] ?? json['title'], 'JM 一番赏'),
      content: jmText(json['content']),
      image: jmResolveAssetUrl(jmText(json['image']), imageHost),
      href: jmText(json['href']),
      cost: jmInt(json['draw']),
      tenCost: jmInt(json['draws']),
      total: total,
      remain: remain,
      startAt: jmText(json['start_at']),
      endAt: jmText(json['end_at']),
      soldOut: jmInt(json['over_bonus']) == 1 || remain <= 0,
    );
  }
}

class JmBonusPage {
  const JmBonusPage({
    required this.items,
    required this.total,
    required this.page,
  });

  final List<JmBonus> items;
  final int total;
  final int page;
}

class JmBonusDetail {
  const JmBonusDetail({required this.item, required this.related});

  final JmBonus item;
  final List<JmBonus> related;

  factory JmBonusDetail.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    return JmBonusDetail(
      item: JmBonus.fromJson(json, imageHost: imageHost),
      related: jmList(json['recommendBonus'])
          .map((item) => JmBonus.fromJson(jmMap(item), imageHost: imageHost))
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
    );
  }
}

class JmBonusDrawResult {
  const JmBonusDrawResult({
    required this.serials,
    this.coin,
    this.sold,
    this.remain,
    this.recordId = '',
    this.drawTime = '',
  });

  final List<String> serials;
  final int? coin;
  final int? sold;
  final int? remain;
  final String recordId;
  final String drawTime;

  factory JmBonusDrawResult.fromJson(Map<String, dynamic> json) {
    final serials = jmList(json['serials'])
        .map((item) => item is Map ? jmText(jmMap(item)['code']) : jmText(item))
        .where((item) => item.trim().isNotEmpty)
        .toList(growable: false);
    final hasCoin = json.containsKey('coin');
    final hasSold = json.containsKey('sold');
    final hasRemain = json.containsKey('remain');
    return JmBonusDrawResult(
      serials: serials,
      coin: hasCoin ? jmInt(json['coin']) : null,
      sold: hasSold ? jmInt(json['sold']) : null,
      remain: hasRemain ? jmInt(json['remain']) : null,
      recordId: jmText(json['record_id']),
      drawTime: jmText(json['draw_time']),
    );
  }
}

class JmFavoriteFolder {
  const JmFavoriteFolder({
    required this.id,
    required this.name,
    required this.count,
  });

  final String id;
  final String name;
  final int count;

  factory JmFavoriteFolder.fromJson(Map<String, dynamic> json) {
    return JmFavoriteFolder(
      id: jmText(json['folder_id'] ?? json['id']),
      name: jmText(json['name'] ?? json['folder_name'], '收藏夹'),
      count: jmInt(json['count'] ?? json['total']),
    );
  }
}

class JmDownloadInfo {
  const JmDownloadInfo({
    required this.available,
    required this.message,
    required this.urls,
  });

  final bool available;
  final String message;
  final List<String> urls;

  factory JmDownloadInfo.fromJson(Map<String, dynamic> json) {
    final status = jmText(json['status']).toLowerCase();
    final urls = <String>{};

    void collect(dynamic value) {
      if (value is String) {
        if (value.startsWith('https://') || value.startsWith('http://')) {
          urls.add(value);
        }
      } else if (value is List) {
        for (final item in value) {
          collect(item);
        }
      } else if (value is Map) {
        for (final item in value.values) {
          collect(item);
        }
      }
    }

    collect(json);
    return JmDownloadInfo(
      available:
          status == '1' ||
          status == 'ok' ||
          status == 'success' ||
          urls.isNotEmpty,
      message: jmText(json['msg'] ?? json['message'] ?? json['error']),
      urls: urls.toList(growable: false),
    );
  }
}

class JmTaskItem {
  const JmTaskItem({
    required this.id,
    required this.name,
    required this.type,
    required this.content,
    this.coin = 0,
    this.ruleData = const {},
    this.progress = 0,
    this.current = 0,
    this.target = 0,
    this.done = false,
  });

  final String id;
  final String name;
  final String type;
  final String content;
  final int coin;
  final Map<String, dynamic> ruleData;
  final double progress;
  final int current;
  final int target;
  final bool done;

  bool get isSelection => type == 'title' || type == 'badge';
  bool get isTitle => type == 'title';
  bool get isBadge => type == 'badge';
  bool get isProgress => type == 'coin' || type == 'exp';
  bool get completed => target > 0 && current >= target;
  bool get canSelect => isTitle && done && id.isNotEmpty;

  String get rewardLabel {
    if (isBadge) return '$coin JCoin';
    if (isProgress) return '+$content ${type == 'coin' ? 'JCoin' : 'EXP'}';
    return '';
  }

  factory JmTaskItem.fromJson(Map<String, dynamic> json) {
    final rawRuleData = json['rule_data'];
    Map<String, dynamic> ruleData = jmMap(rawRuleData);
    if (ruleData.isEmpty) {
      final rawRule = jmText(json['rule']);
      if (rawRule.isNotEmpty) {
        try {
          ruleData = jmMap(jsonDecode(rawRule));
        } catch (_) {}
      }
    }
    final current = jmInt(
      json['current'] ??
          ruleData['unique'] ??
          json['count'] ??
          json['progress'],
    );
    final target = jmInt(
      json['target'] ?? json['total'] ?? json['need'] ?? ruleData['value'],
    );
    final explicit = jmDouble(json['percent'] ?? json['progress_percent']);
    final progress = explicit > 0
        ? (explicit > 1 ? explicit / 100 : explicit)
        : target > 0
        ? (current / target).clamp(0.0, 1.0)
        : 0.0;
    return JmTaskItem(
      id: jmText(json['id'] ?? json['task_id']),
      name: jmText(json['name'] ?? json['title'], '任务'),
      type: jmText(json['type']),
      content: jmText(json['content'] ?? json['description']),
      coin: jmInt(json['coin']),
      ruleData: ruleData,
      progress: progress.toDouble(),
      current: current,
      target: target,
      done: jmBool(json['done'] ?? json['claimed'] ?? json['is_finished']),
    );
  }
}

class JmTaskPage {
  const JmTaskPage({required this.items, required this.message});

  final List<JmTaskItem> items;
  final String message;

  factory JmTaskPage.fromJson(Map<String, dynamic> json) {
    final container = jmMap(json['data']);
    final raw = jmList(
      json['list'] ?? container['list'] ?? json['items'] ?? json['value'],
    );
    return JmTaskPage(
      items: raw
          .map((item) => JmTaskItem.fromJson(jmMap(item)))
          .where((item) => item.name.isNotEmpty)
          .toList(growable: false),
      message: jmText(json['msg'] ?? container['msg']),
    );
  }
}

class JmTagBlockItem {
  const JmTagBlockItem({required this.tag, required this.blocked});

  final String tag;
  final bool blocked;

  factory JmTagBlockItem.fromJson(Map<String, dynamic> json) => JmTagBlockItem(
    tag: jmText(json['tag']),
    blocked: jmBool(json['blocked']),
  );
}

class JmTagBlockSetting {
  const JmTagBlockSetting({
    required this.editable,
    required this.unlocked,
    required this.level,
    required this.levelOk,
    required this.lockReason,
    required this.lastConfirmAt,
    required this.nextEditableAt,
    required this.confirmNextPreview,
    required this.updatedAtDisplay,
    required this.savedTags,
    required this.tagList,
  });

  final bool editable;
  final bool unlocked;
  final int level;
  final bool levelOk;
  final String lockReason;
  final String lastConfirmAt;
  final String nextEditableAt;
  final String confirmNextPreview;
  final String updatedAtDisplay;
  final List<String> savedTags;
  final List<JmTagBlockItem> tagList;

  bool get canEdit => editable && unlocked && levelOk && level >= 8;

  factory JmTagBlockSetting.fromJson(Map<String, dynamic> json) {
    return JmTagBlockSetting(
      editable: jmBool(json['editable']),
      unlocked: jmBool(json['unlocked']),
      level: jmInt(json['level']),
      levelOk: jmBool(json['level_ok']),
      lockReason: jmText(json['lock_reason']),
      lastConfirmAt: jmText(json['last_confirm_at']),
      nextEditableAt: jmText(json['next_editable_at']),
      confirmNextPreview: jmText(json['confirm_next_preview']),
      updatedAtDisplay: jmText(json['updated_at_display']),
      savedTags: jmStringList(json['saved_tags']),
      tagList: jmList(json['tag_list'])
          .map((item) => JmTagBlockItem.fromJson(jmMap(item)))
          .where((item) => item.tag.isNotEmpty)
          .toList(growable: false),
    );
  }
}
