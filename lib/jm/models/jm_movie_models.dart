import 'jm_models.dart';

String _moviePhotoUrl(Map<String, dynamic> json, {String imageHost = ''}) {
  final raw = jmText(json['photo'] ?? json['image'] ?? json['cover']).trim();
  if (raw.isEmpty || raw.startsWith('http://') || raw.startsWith('https://')) {
    return raw;
  }
  final host = imageHost.replaceAll(RegExp(r'/+$'), '');
  if (host.isEmpty) return raw;
  return '$host/${raw.replaceFirst(RegExp(r'^/+'), '')}';
}

class JmMovieSummary {
  const JmMovieSummary({
    required this.id,
    required this.title,
    required this.photo,
    required this.date,
    required this.views,
    required this.videoType,
    required this.duration,
    required this.description,
  });

  final String id;
  final String title;
  final String photo;
  final String date;
  final int views;
  final String videoType;
  final String duration;
  final String description;

  factory JmMovieSummary.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
    String videoTypeOverride = '',
  }) {
    return JmMovieSummary(
      id: jmText(json['vid'] ?? json['id']).trim(),
      title: jmText(json['title'] ?? json['name'], '未命名影片'),
      photo: _moviePhotoUrl(json, imageHost: imageHost),
      date: jmText(json['date'] ?? json['updated_at']),
      views: jmInt(json['view'] ?? json['views']),
      videoType: videoTypeOverride.isNotEmpty
          ? videoTypeOverride
          : jmText(json['video_type'] ?? json['type']),
      duration: jmText(json['duration'] ?? json['time']),
      description: jmText(json['description'] ?? json['desc']),
    );
  }
}

class JmMoviePage {
  const JmMoviePage({
    required this.items,
    required this.total,
    required this.page,
  });

  final List<JmMovieSummary> items;
  final int total;
  final int page;
}

class JmMovieDetail {
  const JmMovieDetail({
    required this.video,
    required this.videoSrc,
    required this.fullUrl,
    required this.factory,
    required this.characters,
    required this.girls,
    required this.tags,
    required this.description,
    required this.relatedVideos,
    required this.videoSeries,
    required this.originalManga,
  });

  final JmMovieSummary video;
  final String videoSrc;
  final String fullUrl;
  final String factory;
  final String characters;
  final List<String> girls;
  final List<String> tags;
  final String description;
  final List<JmMovieSummary> relatedVideos;
  final List<JmMovieSummary> videoSeries;
  final List<JmComicSummary> originalManga;

  factory JmMovieDetail.fromJson(
    Map<String, dynamic> json, {
    String imageHost = '',
    String videoTypeOverride = '',
  }) {
    final video = jmMap(json['video']);
    final related = jmList(json['related_videos'])
        .map(
          (item) => JmMovieSummary.fromJson(
            jmMap(item),
            imageHost: imageHost,
            videoTypeOverride: videoTypeOverride,
          ),
        )
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
    final series = jmList(json['videoSeries'])
        .map(
          (item) => JmMovieSummary.fromJson(
            jmMap(item),
            imageHost: imageHost,
            videoTypeOverride: videoTypeOverride,
          ),
        )
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
    final comics = jmList(json['originalManga'])
        .map(
          (item) => JmComicSummary.fromJson(jmMap(item), imageHost: imageHost),
        )
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
    return JmMovieDetail(
      video: JmMovieSummary.fromJson(
        video,
        imageHost: imageHost,
        videoTypeOverride: videoTypeOverride,
      ),
      videoSrc: jmText(video['video_src'] ?? json['video_src']),
      fullUrl: jmText(video['full_url'] ?? json['full_url']),
      factory: jmText(video['factory']),
      characters: jmText(video['characters']),
      girls: jmStringList(video['girls']),
      tags: jmStringList(video['tags']),
      description: jmText(video['description'] ?? json['description']),
      relatedVideos: related,
      videoSeries: series,
      originalManga: comics,
    );
  }
}
