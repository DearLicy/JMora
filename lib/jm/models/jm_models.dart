import 'dart:convert';

String jmText(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  if (value is String) return value;
  if (value is num || value is bool) return '$value';
  return fallback;
}

int jmInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(jmText(value)) ?? fallback;
}

double jmDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse(jmText(value)) ?? fallback;
}

bool jmBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final text = jmText(value).toLowerCase();
  if (text == 'true' || text == '1' || text == 'yes' || text == 'ok') {
    return true;
  }
  if (text == 'false' || text == '0' || text == 'no') return false;
  return fallback;
}

Map<String, dynamic> jmMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry('$key', item));
  }
  return const {};
}

List<dynamic> jmList(dynamic value) {
  if (value is List) return value;
  if (value is String && value.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is List) return decoded;
    } catch (_) {}
  }
  return const [];
}

List<String> jmStringList(dynamic value) {
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is List) return jmStringList(decoded);
      } catch (_) {}
    }
    return trimmed
        .split(RegExp(r'[\s,，、|]+'))
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
  return jmList(value)
      .map((item) => jmText(item).trim())
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}

String jmCoverUrl(String imageHost, String id, [String suffix = '.jpg']) {
  final host = imageHost.replaceAll(RegExp(r'/+$'), '');
  if (host.isEmpty || id.isEmpty) return '';
  return '$host/media/albums/$id$suffix';
}

class JmRoute {
  const JmRoute({
    required this.host,
    required this.name,
    this.latencyMs,
    this.speedMbps,
    this.status = JmRouteStatus.unknown,
  });

  final String host;
  final String name;
  final double? latencyMs;
  final double? speedMbps;
  final JmRouteStatus status;

  String get baseUrl => 'https://$host/';

  JmRoute copyWith({
    double? latencyMs,
    double? speedMbps,
    JmRouteStatus? status,
  }) {
    return JmRoute(
      host: host,
      name: name,
      latencyMs: latencyMs ?? this.latencyMs,
      speedMbps: speedMbps ?? this.speedMbps,
      status: status ?? this.status,
    );
  }
}

enum JmRouteStatus { unknown, testing, smooth, normal, slow, offline }

class JmAppSettings {
  const JmAppSettings({
    required this.baseUrl,
    required this.imageHost,
    required this.mainWebHost,
    required this.routes,
    required this.imageSources,
    required this.version,
  });

  final String baseUrl;
  final String imageHost;
  final String mainWebHost;
  final List<JmRoute> routes;
  final List<JmImageSource> imageSources;
  final String version;

  factory JmAppSettings.empty() => const JmAppSettings(
    baseUrl: '',
    imageHost: '',
    mainWebHost: '18comic.vip',
    routes: [],
    imageSources: [],
    version: '',
  );

  factory JmAppSettings.fromJson(
    Map<String, dynamic> json, {
    required String baseUrl,
    required List<JmRoute> routes,
  }) {
    final sources = jmList(json['app_shunts'])
        .map((item) => JmImageSource.fromJson(jmMap(item)))
        .where((item) => item.key.isNotEmpty)
        .toList(growable: false);
    return JmAppSettings(
      baseUrl: jmText(json['base_url'], baseUrl),
      imageHost: jmText(json['img_host']).replaceAll(RegExp(r'/+$'), ''),
      mainWebHost: jmText(json['main_web_host'], '18comic.vip'),
      routes: routes,
      imageSources: sources,
      version: jmText(json['jm3_version'] ?? json['version']),
    );
  }
}

class JmImageSource {
  const JmImageSource({required this.key, required this.title});

  final String key;
  final String title;

  factory JmImageSource.fromJson(Map<String, dynamic> json) {
    final rawKey = json['key'];
    return JmImageSource(
      key: rawKey == null
          ? ''
          : rawKey is num
          ? '${rawKey.toInt()}'
          : jmText(rawKey),
      title: jmText(json['title'], '圖源'),
    );
  }
}

class JmComicSummary {
  const JmComicSummary({
    required this.id,
    required this.name,
    required this.author,
    required this.description,
    required this.coverUrl,
    required this.category,
    required this.subCategory,
    required this.updateAt,
    required this.addDate,
    required this.isFavorite,
    required this.liked,
  });

  final String id;
  final String name;
  final String author;
  final String description;
  final String coverUrl;
  final String category;
  final String subCategory;
  final int updateAt;
  final String addDate;
  final bool isFavorite;
  final bool liked;

  String get displayTitle => name.trim().isEmpty ? 'JM$id' : name.trim();

  factory JmComicSummary.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    final id = jmText(json['id']);
    final category = jmMap(json['category']);
    final sub = jmMap(json['category_sub']);
    return JmComicSummary(
      id: id,
      name: jmText(json['name'] ?? json['title']),
      author: jmText(json['author']),
      description: jmText(json['description']),
      coverUrl: jmText(json['image']).isNotEmpty
          ? jmText(json['image'])
          : jmCoverUrl(imageHost, id),
      category: jmText(category['title']),
      subCategory: jmText(sub['title']),
      updateAt: jmInt(json['update_at'] ?? json['updateAt']),
      addDate: jmText(json['adddate'] ?? json['add_date']),
      isFavorite: jmBool(json['is_favorite'] ?? json['isFavorite']),
      liked: jmBool(json['liked']),
    );
  }

  JmComicSummary copyWith({bool? isFavorite, bool? liked, String? coverUrl}) {
    return JmComicSummary(
      id: id,
      name: name,
      author: author,
      description: description,
      coverUrl: coverUrl ?? this.coverUrl,
      category: category,
      subCategory: subCategory,
      updateAt: updateAt,
      addDate: addDate,
      isFavorite: isFavorite ?? this.isFavorite,
      liked: liked ?? this.liked,
    );
  }
}

class JmChapter {
  const JmChapter({required this.id, required this.name, required this.sort});

  final String id;
  final String name;
  final int sort;

  factory JmChapter.fromJson(Map<String, dynamic> json) {
    return JmChapter(
      id: jmText(json['id']),
      name: jmText(json['name'], '章节'),
      sort: jmInt(json['sort']),
    );
  }
}

class JmComicDetail {
  const JmComicDetail({
    required this.id,
    required this.name,
    required this.description,
    required this.coverUrl,
    required this.authors,
    required this.tags,
    required this.works,
    required this.actors,
    required this.series,
    required this.related,
    required this.seriesId,
    required this.totalPhotos,
    required this.totalViews,
    required this.likes,
    required this.commentCount,
    required this.addTime,
    required this.isFavorite,
    required this.liked,
    required this.price,
    required this.purchased,
  });

  final String id;
  final String name;
  final String description;
  final String coverUrl;
  final List<String> authors;
  final List<String> tags;
  final List<String> works;
  final List<String> actors;
  final List<JmChapter> series;
  final List<JmComicSummary> related;
  final String seriesId;
  final int totalPhotos;
  final int totalViews;
  final int likes;
  final int commentCount;
  final int addTime;
  final bool isFavorite;
  final bool liked;
  final String price;
  final String purchased;

  bool get isSeries => series.isNotEmpty;
  String get displayTitle => name.trim().isEmpty ? 'JM$id' : name.trim();

  factory JmComicDetail.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    final id = jmText(json['id']);
    return JmComicDetail(
      id: id,
      name: jmText(json['name']),
      description: jmText(json['description']),
      coverUrl: jmCoverUrl(imageHost, id),
      authors: jmStringList(json['author']),
      tags: jmStringList(json['tags']),
      works: jmStringList(json['works']),
      actors: jmStringList(json['actors']),
      series: jmList(json['series'])
          .map((item) => JmChapter.fromJson(jmMap(item)))
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      related: jmList(json['related_list'])
          .map(
            (item) =>
                JmComicSummary.fromJson(jmMap(item), imageHost: imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
      seriesId: jmText(json['series_id']),
      totalPhotos: jmInt(json['total_photos']),
      totalViews: jmInt(json['total_views']),
      likes: jmInt(json['likes']),
      commentCount: jmInt(json['comment_total']),
      addTime: jmInt(json['addtime']),
      isFavorite: jmBool(json['is_favorite']),
      liked: jmBool(json['liked']),
      price: jmText(json['price']),
      purchased: jmText(json['purchased']),
    );
  }

  JmComicDetail copyWith({bool? isFavorite, bool? liked}) {
    return JmComicDetail(
      id: id,
      name: name,
      description: description,
      coverUrl: coverUrl,
      authors: authors,
      tags: tags,
      works: works,
      actors: actors,
      series: series,
      related: related,
      seriesId: seriesId,
      totalPhotos: totalPhotos,
      totalViews: totalViews,
      likes: likes,
      commentCount: commentCount,
      addTime: addTime,
      isFavorite: isFavorite ?? this.isFavorite,
      liked: liked ?? this.liked,
      price: price,
      purchased: purchased,
    );
  }

  String get firstReadId => series.isEmpty ? id : series.first.id;
}

class JmImagePage {
  const JmImagePage({required this.page, required this.url});

  final int page;
  final String url;

  factory JmImagePage.fromJson(Map<String, dynamic> json) {
    return JmImagePage(
      page: jmInt(json['page']),
      url: jmText(json['image'] ?? json['url']),
    );
  }
}

class JmReadData {
  const JmReadData({
    required this.id,
    required this.name,
    required this.scrambleId,
    required this.totalPage,
    required this.images,
    required this.seriesId,
  });

  final String id;
  final String name;
  final String scrambleId;
  final int totalPage;
  final List<JmImagePage> images;
  final String seriesId;

  factory JmReadData.fromJson(Map<String, dynamic> json) {
    final images = jmList(json['images'])
        .map((item) => JmImagePage.fromJson(jmMap(item)))
        .where((item) => item.url.isNotEmpty)
        .toList(growable: false);
    return JmReadData(
      id: jmText(json['id']),
      name: jmText(json['name']),
      scrambleId: jmText(json['scramble_id'], '220980'),
      totalPage: jmInt(json['total_page'], images.length),
      images: images,
      seriesId: jmText(json['series_id']),
    );
  }
}

class JmPromoteSection {
  const JmPromoteSection({
    required this.id,
    required this.title,
    required this.type,
    required this.filterValue,
    required this.items,
  });

  final String id;
  final String title;
  final String type;
  final String filterValue;
  final List<JmComicSummary> items;

  factory JmPromoteSection.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    return JmPromoteSection(
      id: jmText(json['id']),
      title: jmText(json['title'], '推荐漫画'),
      type: jmText(json['type']),
      filterValue: jmText(json['filter_val']),
      items: jmList(json['content'])
          .map(
            (item) =>
                JmComicSummary.fromJson(jmMap(item), imageHost: imageHost),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
    );
  }
}

class JmSearchResult {
  const JmSearchResult({
    required this.items,
    required this.total,
    required this.page,
    required this.query,
  });

  final List<JmComicSummary> items;
  final int total;
  final int page;
  final String query;

  factory JmSearchResult.fromJson(
    Map<String, dynamic> json, {
    required int page,
    String imageHost = '',
  }) {
    final items = jmList(json['content'])
        .map(
          (item) => JmComicSummary.fromJson(jmMap(item), imageHost: imageHost),
        )
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
    return JmSearchResult(
      items: items,
      total: jmInt(json['total']),
      page: page,
      query: jmText(json['search_query']),
    );
  }
}

class JmCategory {
  const JmCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.type,
    required this.subCategories,
  });

  final String id;
  final String name;
  final String slug;
  final String type;
  final List<JmSubCategory> subCategories;

  factory JmCategory.fromJson(Map<String, dynamic> json) {
    return JmCategory(
      id: jmText(json['id']),
      name: jmText(json['name']),
      slug: jmText(json['slug']),
      type: jmText(json['type']),
      subCategories: jmList(json['sub_categories'])
          .map((item) => JmSubCategory.fromJson(jmMap(item)))
          .toList(growable: false),
    );
  }
}

class JmSubCategory {
  const JmSubCategory({
    required this.id,
    required this.name,
    required this.slug,
  });

  final String id;
  final String name;
  final String slug;

  factory JmSubCategory.fromJson(Map<String, dynamic> json) {
    return JmSubCategory(
      id: jmText(json['CID'] ?? json['id']),
      name: jmText(json['name']),
      slug: jmText(json['slug']),
    );
  }
}

class JmCategoryBlock {
  const JmCategoryBlock({required this.title, required this.tags});

  final String title;
  final List<String> tags;

  factory JmCategoryBlock.fromJson(Map<String, dynamic> json) {
    return JmCategoryBlock(
      title: jmText(json['title']),
      tags: jmStringList(json['content']),
    );
  }
}

class JmCategoryCatalog {
  const JmCategoryCatalog({required this.categories, required this.blocks});

  final List<JmCategory> categories;
  final List<JmCategoryBlock> blocks;

  factory JmCategoryCatalog.fromJson(Map<String, dynamic> json) {
    final raw = json['categories'] ?? json;
    return JmCategoryCatalog(
      categories: jmList(raw)
          .map((item) => JmCategory.fromJson(jmMap(item)))
          .where((item) => item.name.isNotEmpty)
          .toList(growable: false),
      blocks: jmList(json['blocks'])
          .map((item) => JmCategoryBlock.fromJson(jmMap(item)))
          .where((item) => item.title.isNotEmpty)
          .toList(growable: false),
    );
  }
}

class JmUser {
  const JmUser({
    required this.uid,
    required this.username,
    required this.email,
    required this.photo,
    required this.coin,
    required this.level,
    required this.levelName,
    required this.exp,
    required this.nextLevelExp,
    required this.expPercent,
    required this.favorites,
    required this.favoriteLimit,
    required this.adFree,
    required this.badges,
    required this.session,
    required this.token,
  });

  final String uid;
  final String username;
  final String email;
  final String photo;
  final int coin;
  final int level;
  final String levelName;
  final int exp;
  final int nextLevelExp;
  final int expPercent;
  final int favorites;
  final int favoriteLimit;
  final bool adFree;
  final List<String> badges;
  final String session;
  final String token;

  bool get isLoggedIn => token.isNotEmpty;

  factory JmUser.fromJson(Map<String, dynamic> json) {
    return JmUser(
      uid: jmText(json['uid']),
      username: jmText(json['username']),
      email: jmText(json['email']),
      photo: jmText(json['photo']),
      coin: jmInt(json['coin']),
      level: jmInt(json['level']),
      levelName: jmText(json['level_name']),
      exp: jmInt(json['exp']),
      nextLevelExp: jmInt(json['nextLevelExp']),
      expPercent: jmInt(json['expPercent']),
      favorites: jmInt(json['album_favorites']),
      favoriteLimit: jmInt(json['album_favorites_max']),
      adFree: jmBool(json['ad_free']),
      badges: jmStringList(json['badges']),
      session: jmText(json['s']),
      token: jmText(json['jwttoken']),
    );
  }

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'username': username,
    'email': email,
    'photo': photo,
    'coin': coin,
    'level': level,
    'level_name': levelName,
    'exp': exp,
    'nextLevelExp': nextLevelExp,
    'expPercent': expPercent,
    'album_favorites': favorites,
    'album_favorites_max': favoriteLimit,
    'ad_free': adFree,
    'badges': badges,
    's': session,
    'jwttoken': token,
  };

  JmUser copyWith({
    int? coin,
    String? levelName,
    int? exp,
    int? nextLevelExp,
    int? expPercent,
    int? favorites,
    List<String>? badges,
  }) {
    return JmUser(
      uid: uid,
      username: username,
      email: email,
      photo: photo,
      coin: coin ?? this.coin,
      level: level,
      levelName: levelName ?? this.levelName,
      exp: exp ?? this.exp,
      nextLevelExp: nextLevelExp ?? this.nextLevelExp,
      expPercent: expPercent ?? this.expPercent,
      favorites: favorites ?? this.favorites,
      favoriteLimit: favoriteLimit,
      adFree: adFree,
      badges: badges ?? this.badges,
      session: session,
      token: token,
    );
  }
}

class JmDailyCell {
  const JmDailyCell({
    required this.day,
    required this.signed,
    required this.bonus,
  });

  final int day;
  final bool signed;
  final bool bonus;

  factory JmDailyCell.fromJson(Map<String, dynamic> json) {
    return JmDailyCell(
      day: jmInt(json['date']),
      signed: jmBool(json['signed']),
      bonus: jmBool(json['bonus']),
    );
  }
}

class JmDailyData {
  const JmDailyData({
    required this.dailyId,
    required this.eventName,
    required this.threeDaysCoin,
    required this.threeDaysExp,
    required this.sevenDaysCoin,
    required this.sevenDaysExp,
    required this.progress,
    required this.record,
    required this.makeupUsed,
    required this.makeupLimit,
    required this.makeupAvailable,
    required this.background,
  });

  final String dailyId;
  final String eventName;
  final int threeDaysCoin;
  final int threeDaysExp;
  final int sevenDaysCoin;
  final int sevenDaysExp;
  final String progress;
  final List<JmDailyCell> record;
  final int makeupUsed;
  final int makeupLimit;
  final bool makeupAvailable;
  final String background;

  factory JmDailyData.fromJson(Map<String, dynamic> json) {
    final record = <JmDailyCell>[];
    for (final group in jmList(json['record'])) {
      for (final item in jmList(group)) {
        record.add(JmDailyCell.fromJson(jmMap(item)));
      }
    }
    return JmDailyData(
      dailyId: jmText(json['daily_id']),
      eventName: jmText(json['event_name'], '每日签到'),
      threeDaysCoin: jmInt(json['three_days_coin']),
      threeDaysExp: jmInt(json['three_days_exp']),
      sevenDaysCoin: jmInt(json['seven_days_coin']),
      sevenDaysExp: jmInt(json['seven_days_exp']),
      progress: jmText(json['currentProgress']),
      record: record,
      makeupUsed: jmInt(json['makeup_used']),
      makeupLimit: jmInt(json['makeup_limit'], 5),
      makeupAvailable: jmBool(json['makeup_available']),
      background: jmText(json['background_phone'] ?? json['background_pc']),
    );
  }
}

class JmPagedComics {
  const JmPagedComics({
    required this.items,
    required this.total,
    required this.page,
  });

  final List<JmComicSummary> items;
  final int total;
  final int page;
}

enum JmFavoriteType { add, edit, move, remove, unknown }

class JmFavoriteResult {
  const JmFavoriteResult({
    required this.status,
    required this.type,
    required this.message,
  });

  factory JmFavoriteResult.fromJson(Map<String, dynamic> json) {
    final typeText = jmText(json['type']).toLowerCase();
    final type = switch (typeText) {
      'add' => JmFavoriteType.add,
      'edit' => JmFavoriteType.edit,
      'move' => JmFavoriteType.move,
      'remove' => JmFavoriteType.remove,
      _ => JmFavoriteType.unknown,
    };
    final message = jmText(json['msg'] ?? json['errorMsg'] ?? json['message']);
    return JmFavoriteResult(
      status: jmText(json['status'], 'error'),
      type: type,
      message: message.isNotEmpty
          ? message
          : type == JmFavoriteType.remove
          ? '已取消收藏'
          : '操作成功',
    );
  }

  final String status;
  final JmFavoriteType type;
  final String message;

  bool get success => status == 'ok' || status == 'success' || status == '200';
  bool get isFavorite => type != JmFavoriteType.remove;
}

enum JmReadingKind { comic, novel, article }

class JmReadingPosition {
  const JmReadingPosition({
    this.kind = JmReadingKind.comic,
    required this.albumId,
    required this.readId,
    required this.chapterTitle,
    this.albumTitle = '',
    this.coverUrl = '',
    required this.page,
    this.progress = 0,
    required this.updatedAt,
  });

  final JmReadingKind kind;
  final String albumId;
  final String readId;
  final String chapterTitle;
  final String albumTitle;
  final String coverUrl;
  final int page;
  final double progress;
  final int updatedAt;

  String get contentKey => '${kind.name}:$albumId';

  String get displayTitle => albumTitle.isEmpty ? 'JM$albumId' : albumTitle;

  String get kindLabel => switch (kind) {
    JmReadingKind.comic => '漫画',
    JmReadingKind.novel => '小说',
    JmReadingKind.article => '专栏',
  };

  String get progressLabel {
    final percent = (progress.clamp(0, 1) * 100).round();
    return switch (kind) {
      JmReadingKind.comic =>
        chapterTitle.isEmpty ? '第 $page 页' : '$chapterTitle · 第 $page 页',
      JmReadingKind.novel =>
        chapterTitle.isEmpty ? '已读 $percent%' : '$chapterTitle · $percent%',
      JmReadingKind.article => percent <= 0 ? '继续阅读' : '已读 $percent%',
    };
  }

  bool sameContent(JmReadingPosition other) => contentKey == other.contentKey;

  JmReadingPosition copyWith({
    JmReadingKind? kind,
    String? albumId,
    String? readId,
    String? chapterTitle,
    String? albumTitle,
    String? coverUrl,
    int? page,
    double? progress,
    int? updatedAt,
  }) {
    return JmReadingPosition(
      kind: kind ?? this.kind,
      albumId: albumId ?? this.albumId,
      readId: readId ?? this.readId,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      albumTitle: albumTitle ?? this.albumTitle,
      coverUrl: coverUrl ?? this.coverUrl,
      page: page ?? this.page,
      progress: progress ?? this.progress,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory JmReadingPosition.fromJson(Map<String, dynamic> json) {
    final kind = switch (jmText(json['kind']).toLowerCase()) {
      'novel' => JmReadingKind.novel,
      'article' => JmReadingKind.article,
      _ => JmReadingKind.comic,
    };
    return JmReadingPosition(
      kind: kind,
      albumId: jmText(json['albumId']),
      readId: jmText(json['readId']),
      chapterTitle: jmText(json['chapterTitle']),
      albumTitle: jmText(json['albumTitle']),
      coverUrl: jmText(json['coverUrl']),
      page: jmInt(json['page'], 1),
      progress: jmDouble(json['progress']).clamp(0, 1).toDouble(),
      updatedAt: jmInt(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'albumId': albumId,
    'readId': readId,
    'chapterTitle': chapterTitle,
    'albumTitle': albumTitle,
    'coverUrl': coverUrl,
    'page': page,
    'progress': progress,
    'updatedAt': updatedAt,
  };
}

class JmNotificationItem {
  const JmNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.content,
    required this.date,
    required this.read,
  });

  final String id;
  final String type;
  final String title;
  final String content;
  final String date;
  final bool read;

  factory JmNotificationItem.fromJson(Map<String, dynamic> json) {
    return JmNotificationItem(
      id: jmText(json['id']),
      type: jmText(json['type']),
      title: jmText(json['title'], '站内通知'),
      content: jmText(json['content']),
      date: jmText(json['date']),
      read: jmBool(json['read']),
    );
  }

  String get plainContent {
    var text = content
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&yen;', '¥')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"');
    text = text
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.trim();
  }
}

class JmNotificationPage {
  const JmNotificationPage({
    required this.items,
    required this.unreadCount,
    required this.page,
    this.total = 0,
  });

  final List<JmNotificationItem> items;
  final int unreadCount;
  final int page;
  final int total;
}
