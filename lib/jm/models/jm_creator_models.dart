import 'jm_extended_models.dart';
import 'jm_models.dart';

/// Creator-library payloads are wrapped differently by the website and APP.
/// Keep a single tolerant unwrap so callers can consume both `data` and
/// `data.data` without duplicating endpoint-specific parsing.
Map<String, dynamic> jmCreatorPayload(Map<String, dynamic> json) {
  var current = json;
  for (var depth = 0; depth < 4; depth++) {
    final nested = jmMap(current['data']);
    if (nested.isEmpty) break;
    final hasPageShape =
        current.containsKey('content') ||
        current.containsKey('list') ||
        current.containsKey('items') ||
        current.containsKey('related_works') ||
        current.containsKey('images') ||
        current.containsKey('author_name') ||
        current.containsKey('work_title');
    if (hasPageShape) break;
    current = nested;
  }
  return current;
}

String _creatorAsset(String value, String imageHost) {
  return jmResolveAssetUrl(value, imageHost);
}

class JmCreatorAuthor {
  const JmCreatorAuthor({
    required this.id,
    required this.name,
    required this.updateDate,
    required this.avatar,
    required this.background,
  });

  final String id;
  final String name;
  final String updateDate;
  final String avatar;
  final String background;

  bool get hasAvatar => avatar.trim().isNotEmpty;
  bool get hasBackground => background.trim().isNotEmpty;

  factory JmCreatorAuthor.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    final payload = jmCreatorPayload(json);
    return JmCreatorAuthor(
      id: jmText(
        payload['id'] ?? payload['author_id'] ?? payload['creator_id'],
      ),
      name: jmText(
        payload['author_name'] ?? payload['name'] ?? payload['title'],
        '未命名作者',
      ),
      updateDate: jmText(
        payload['update_date'] ?? payload['date'] ?? payload['updated_at'],
      ),
      avatar: _creatorAsset(
        jmText(
          payload['author_avatar'] ?? payload['avatar'] ?? payload['icon'],
        ),
        imageHost,
      ),
      background: _creatorAsset(
        jmText(
          payload['background_image'] ??
              payload['banner'] ??
              payload['background'],
        ),
        imageHost,
      ),
    );
  }
}

class JmCreatorWork {
  const JmCreatorWork({
    required this.id,
    required this.title,
    required this.image,
    required this.date,
    required this.platformName,
    required this.authorName,
    required this.authorId,
  });

  final String id;
  final String title;
  final String image;
  final String date;
  final String platformName;
  final String authorName;
  final String authorId;

  bool get hasImage => image.trim().isNotEmpty;

  factory JmCreatorWork.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    final payload = jmCreatorPayload(json);
    return JmCreatorWork(
      id: jmText(payload['id'] ?? payload['work_id']),
      title: jmText(
        payload['work_title'] ?? payload['title'] ?? payload['name'],
        '未命名创作',
      ),
      image: _creatorAsset(
        jmText(payload['work_image'] ?? payload['image'] ?? payload['cover']),
        imageHost,
      ),
      date: jmText(
        payload['work_date'] ?? payload['date'] ?? payload['addtime'],
      ),
      platformName: jmText(
        payload['platform_name'] ?? payload['source'] ?? payload['service'],
      ),
      authorName: jmText(
        payload['author_name'] ?? payload['creator_name'],
        '未命名作者',
      ),
      authorId: jmText(payload['author_id'] ?? payload['creator_id']),
    );
  }
}

class JmCreatorFilterOption {
  const JmCreatorFilterOption({required this.value, required this.label});

  final String value;
  final String label;

  factory JmCreatorFilterOption.fromJson(dynamic value) {
    if (value is! Map && value is! String) {
      return const JmCreatorFilterOption(value: '', label: '');
    }
    if (value is String) {
      final text = value.trim();
      return JmCreatorFilterOption(value: text, label: text);
    }
    final json = jmMap(value);
    final service = jmText(
      json['service'] ?? json['value'] ?? json['source'] ?? json['id'],
    );
    return JmCreatorFilterOption(
      value: service,
      label: jmText(json['name'] ?? json['label'] ?? json['title'], service),
    );
  }
}

class JmCreatorFilters {
  const JmCreatorFilters({required this.languages, required this.sources});

  final List<String> languages;
  final List<JmCreatorFilterOption> sources;

  bool get isEmpty => languages.isEmpty && sources.isEmpty;

  factory JmCreatorFilters.fromJson(dynamic value) {
    final json = jmMap(value);
    final languageRaw = json['language'] ?? json['languages'];
    final languages = languageRaw is List
        ? languageRaw
              .map((item) {
                if (item is Map) {
                  final map = jmMap(item);
                  return jmText(map['name'] ?? map['label'] ?? map['value']);
                }
                return jmText(item);
              })
              .where((item) => item.isNotEmpty)
              .toList(growable: false)
        : jmStringList(languageRaw);
    final sources = jmList(json['source'] ?? json['sources'])
        .map(JmCreatorFilterOption.fromJson)
        .where((item) => item.value.isNotEmpty)
        .toList(growable: false);
    return JmCreatorFilters(languages: languages, sources: sources);
  }
}

String _creatorListField(Map<String, dynamic> json) {
  if (json.containsKey('content')) return 'content';
  if (json.containsKey('list')) return 'list';
  if (json.containsKey('items')) return 'items';
  return 'content';
}

class JmCreatorAuthorPage {
  const JmCreatorAuthorPage({
    required this.items,
    required this.total,
    required this.page,
  });

  final List<JmCreatorAuthor> items;
  final int total;
  final int page;

  factory JmCreatorAuthorPage.fromJson(
    Map<String, dynamic> json, {
    int page = 1,
    String imageHost = '',
  }) {
    final payload = jmCreatorPayload(json);
    final raw = jmList(payload[_creatorListField(payload)]);
    final items = raw
        .map(
          (item) => JmCreatorAuthor.fromJson(jmMap(item), imageHost: imageHost),
        )
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
    return JmCreatorAuthorPage(
      items: items,
      total: jmInt(payload['total'], items.length),
      page: jmInt(payload['page'], page),
    );
  }
}

class JmCreatorWorkListPage {
  const JmCreatorWorkListPage({
    required this.items,
    required this.filters,
    required this.total,
    required this.page,
  });

  final List<JmCreatorWork> items;
  final JmCreatorFilters filters;
  final int total;
  final int page;

  factory JmCreatorWorkListPage.fromJson(
    Map<String, dynamic> json, {
    int page = 1,
    String imageHost = '',
  }) {
    final payload = jmCreatorPayload(json);
    final raw = jmList(payload[_creatorListField(payload)]);
    final items = raw
        .map(
          (item) => JmCreatorWork.fromJson(jmMap(item), imageHost: imageHost),
        )
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
    return JmCreatorWorkListPage(
      items: items,
      filters: JmCreatorFilters.fromJson(payload['filters']),
      total: jmInt(payload['total'], items.length),
      page: jmInt(payload['page'], page),
    );
  }
}

class JmCreatorSponsor {
  const JmCreatorSponsor({
    required this.title,
    required this.url,
    required this.image,
    required this.description,
  });

  final String title;
  final String url;
  final String image;
  final String description;

  bool get canOpen => url.startsWith('http://') || url.startsWith('https://');

  factory JmCreatorSponsor.fromJson(dynamic value, {String imageHost = ''}) {
    if (value is String) {
      return JmCreatorSponsor(
        title: value,
        url: value,
        image: '',
        description: '',
      );
    }
    final json = jmMap(value);
    return JmCreatorSponsor(
      title: jmText(
        json['name'] ?? json['title'] ?? json['platform_name'],
        '支持作者',
      ),
      url: jmText(json['url'] ?? json['link'] ?? json['href']),
      image: jmResolveAssetUrl(
        jmText(json['icon'] ?? json['image'] ?? json['logo']),
        imageHost,
      ),
      description: jmText(
        json['description'] ?? json['subtitle'] ?? json['desc'],
      ),
    );
  }
}

class JmCreatorProfile {
  const JmCreatorProfile({
    required this.creatorId,
    required this.authorName,
    required this.workTitle,
    required this.workDate,
    required this.avatar,
    required this.background,
    required this.sponsors,
    required this.relatedWorks,
    required this.filters,
  });

  final String creatorId;
  final String authorName;
  final String workTitle;
  final String workDate;
  final String avatar;
  final String background;
  final List<JmCreatorSponsor> sponsors;
  final List<JmCreatorWork> relatedWorks;
  final JmCreatorFilters filters;

  factory JmCreatorProfile.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    final payload = jmCreatorPayload(json);
    final related =
        jmList(
              payload['related_works'] ??
                  payload['works'] ??
                  payload['content'],
            )
            .map(
              (item) =>
                  JmCreatorWork.fromJson(jmMap(item), imageHost: imageHost),
            )
            .where((item) => item.id.isNotEmpty)
            .toList(growable: false);
    final sponsorRaw = payload['sponsor'] ?? payload['sponsors'];
    final sponsorItems = sponsorRaw is List
        ? sponsorRaw
        : sponsorRaw == null
        ? const <dynamic>[]
        : <dynamic>[sponsorRaw];
    final sponsors = sponsorItems
        .map((item) => JmCreatorSponsor.fromJson(item, imageHost: imageHost))
        .where((item) => item.title.isNotEmpty || item.url.isNotEmpty)
        .toList(growable: false);
    return JmCreatorProfile(
      creatorId: jmText(payload['id'] ?? payload['creator_id']),
      authorName: jmText(payload['author_name'] ?? payload['name'], '作者'),
      workTitle: jmText(payload['work_title'] ?? payload['title']),
      workDate: jmText(payload['work_date'] ?? payload['date']),
      avatar: _creatorAsset(
        jmText(payload['author_avatar'] ?? payload['avatar']),
        imageHost,
      ),
      background: _creatorAsset(
        jmText(payload['background_image'] ?? payload['banner']),
        imageHost,
      ),
      sponsors: sponsors,
      relatedWorks: related,
      filters: JmCreatorFilters.fromJson(payload['filters']),
    );
  }
}

class JmCreatorWorkInfo {
  const JmCreatorWorkInfo({
    required this.id,
    required this.title,
    required this.workDate,
    required this.authorName,
    required this.relatedWorks,
  });

  final String id;
  final String title;
  final String workDate;
  final String authorName;
  final List<JmCreatorWork> relatedWorks;

  factory JmCreatorWorkInfo.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    final payload = jmCreatorPayload(json);
    return JmCreatorWorkInfo(
      id: jmText(payload['id'] ?? payload['work_id']),
      title: jmText(
        payload['work_title'] ?? payload['title'] ?? payload['name'],
      ),
      workDate: jmText(payload['work_date'] ?? payload['date']),
      authorName: jmText(payload['author_name'] ?? payload['creator_name']),
      relatedWorks:
          jmList(
                payload['related_works'] ??
                    payload['works'] ??
                    payload['content'],
              )
              .map(
                (item) =>
                    JmCreatorWork.fromJson(jmMap(item), imageHost: imageHost),
              )
              .where((item) => item.id.isNotEmpty)
              .toList(growable: false),
    );
  }
}

class JmCreatorImage {
  const JmCreatorImage({required this.page, required this.url});

  final int page;
  final String url;

  factory JmCreatorImage.fromJson(
    dynamic value, {
    required int fallbackPage,
    String imageHost = '',
  }) {
    if (value is String) {
      return JmCreatorImage(
        page: fallbackPage,
        url: _creatorAsset(value, imageHost),
      );
    }
    final json = jmMap(value);
    return JmCreatorImage(
      page: jmInt(json['page'], fallbackPage),
      url: _creatorAsset(jmText(json['image'] ?? json['url']), imageHost),
    );
  }
}

class JmCreatorWorkDetail {
  const JmCreatorWorkDetail({
    required this.id,
    required this.name,
    required this.contentHtml,
    required this.totalPage,
    required this.images,
    required this.relatedWorks,
    required this.workDate,
    required this.authorName,
  });

  final String id;
  final String name;
  final String contentHtml;
  final int totalPage;
  final List<JmCreatorImage> images;
  final List<JmCreatorWork> relatedWorks;
  final String workDate;
  final String authorName;

  String get plainContent => jmPlainHtml(contentHtml);

  factory JmCreatorWorkDetail.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
  }) {
    final payload = jmCreatorPayload(json);
    final rawImages = jmList(payload['images'] ?? payload['image_list']);
    final images =
        rawImages
            .asMap()
            .entries
            .map(
              (entry) => JmCreatorImage.fromJson(
                entry.value,
                fallbackPage: entry.key + 1,
                imageHost: imageHost,
              ),
            )
            .where((item) => item.url.isNotEmpty)
            .toList(growable: false)
          ..sort((a, b) => a.page.compareTo(b.page));
    final related =
        jmList(
              payload['related_works'] ??
                  payload['works'] ??
                  payload['recommend'],
            )
            .map(
              (item) =>
                  JmCreatorWork.fromJson(jmMap(item), imageHost: imageHost),
            )
            .where((item) => item.id.isNotEmpty)
            .toList(growable: false);
    return JmCreatorWorkDetail(
      id: jmText(payload['id'] ?? payload['work_id']),
      name: jmText(payload['name'] ?? payload['title'], '创作者作品'),
      contentHtml: jmText(payload['content'] ?? payload['description']),
      totalPage: jmInt(payload['total_page'], images.length),
      images: images,
      relatedWorks: related,
      workDate: jmText(
        payload['adddt'] ?? payload['addtime'] ?? payload['work_date'],
      ),
      authorName: jmText(payload['author_name'] ?? payload['creator_name']),
    );
  }
}
