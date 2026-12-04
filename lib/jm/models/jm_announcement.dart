import 'dart:convert';

enum JmAnnouncementType {
  notice,
  activity,
  project,
  maintenance;

  static JmAnnouncementType parse(Object? value) {
    final name = value?.toString().trim().toLowerCase() ?? '';
    for (final type in values) {
      if (type.name == name) return type;
    }
    throw FormatException('未知公告类型：$name');
  }
}

enum JmAnnouncementPriority {
  normal,
  important;

  static JmAnnouncementPriority parse(Object? value) {
    final name = value?.toString().trim().toLowerCase() ?? '';
    for (final priority in values) {
      if (priority.name == name) return priority;
    }
    throw FormatException('未知公告优先级：$name');
  }
}

class JmAnnouncementAction {
  const JmAnnouncementAction({required this.label, required this.url});

  final String label;
  final String url;

  factory JmAnnouncementAction.fromJson(Map<String, dynamic> json) {
    final label = (json['label']?.toString() ?? '').trim();
    final uri = Uri.tryParse((json['url']?.toString() ?? '').trim());
    if (label.isEmpty ||
        label.length > 24 ||
        uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty) {
      throw const FormatException('公告按钮无效');
    }
    return JmAnnouncementAction(label: label, url: uri.toString());
  }

  Map<String, dynamic> toJson() => {'label': label, 'url': url};
}

class JmAnnouncement {
  const JmAnnouncement({
    required this.id,
    required this.type,
    required this.priority,
    required this.title,
    required this.body,
    required this.publishedAt,
    this.expiresAt,
    this.action,
  });

  static final RegExp _idPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$');

  final String id;
  final JmAnnouncementType type;
  final JmAnnouncementPriority priority;
  final String title;
  final String body;
  final DateTime publishedAt;
  final DateTime? expiresAt;
  final JmAnnouncementAction? action;

  bool get isImportant => priority == JmAnnouncementPriority.important;

  bool isActiveAt(DateTime now) {
    final utc = now.toUtc();
    return !publishedAt.isAfter(utc) &&
        (expiresAt == null || expiresAt!.isAfter(utc));
  }

  factory JmAnnouncement.fromJson(Map<String, dynamic> json) {
    final id = (json['id']?.toString() ?? '').trim();
    final title = (json['title']?.toString() ?? '').trim();
    final body = (json['body']?.toString() ?? '').trim();
    final publishedAt = DateTime.tryParse(
      json['published_at']?.toString() ?? '',
    )?.toUtc();
    if (!_idPattern.hasMatch(id) ||
        title.isEmpty ||
        title.length > 120 ||
        body.isEmpty ||
        body.length > 8000 ||
        publishedAt == null) {
      throw const FormatException('公告内容无效');
    }
    final rawExpiry = json['expires_at'];
    DateTime? expiresAt;
    if (rawExpiry != null && rawExpiry.toString().trim().isNotEmpty) {
      expiresAt = DateTime.tryParse(rawExpiry.toString())?.toUtc();
      if (expiresAt == null || !expiresAt.isAfter(publishedAt)) {
        throw const FormatException('公告过期时间无效');
      }
    }
    final rawAction = json['action'];
    return JmAnnouncement(
      id: id,
      type: JmAnnouncementType.parse(json['type']),
      priority: JmAnnouncementPriority.parse(json['priority'] ?? 'normal'),
      title: title,
      body: body,
      publishedAt: publishedAt,
      expiresAt: expiresAt,
      action: rawAction is Map
          ? JmAnnouncementAction.fromJson(Map<String, dynamic>.from(rawAction))
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'priority': priority.name,
    'title': title,
    'body': body,
    'published_at': publishedAt.toIso8601String(),
    'expires_at': expiresAt?.toIso8601String(),
    'action': action?.toJson(),
  };
}

class JmAnnouncementFeed {
  const JmAnnouncementFeed({
    required this.updatedAt,
    required this.announcements,
  });

  static const schemaVersion = 1;
  static const maxAnnouncements = 50;

  final DateTime updatedAt;
  final List<JmAnnouncement> announcements;

  factory JmAnnouncementFeed.empty() => JmAnnouncementFeed(
    updatedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    announcements: const [],
  );

  factory JmAnnouncementFeed.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) throw const FormatException('公告文件格式无效');
    final json = Map<String, dynamic>.from(decoded);
    if ((json['schema_version'] as num?)?.toInt() != schemaVersion) {
      throw const FormatException('公告版本不受支持');
    }
    final updatedAt = DateTime.tryParse(
      json['updated_at']?.toString() ?? '',
    )?.toUtc();
    final raw = json['announcements'];
    if (updatedAt == null || raw is! List) {
      throw const FormatException('公告索引无效');
    }
    final items = raw
        .whereType<Map>()
        .map((item) => JmAnnouncement.fromJson(Map<String, dynamic>.from(item)))
        .take(maxAnnouncements)
        .toList(growable: false);
    return JmAnnouncementFeed(updatedAt: updatedAt, announcements: items);
  }

  String toJsonString() => jsonEncode({
    'schema_version': schemaVersion,
    'updated_at': updatedAt.toIso8601String(),
    'announcements': announcements.map((item) => item.toJson()).toList(),
  });
}
