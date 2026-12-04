import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/models/jm_movie_models.dart';

void main() {
  test('movie detail extracts playback and related content', () {
    final detail = JmMovieDetail.fromJson({
      'video': {
        'vid': '42',
        'title': '测试影片',
        'photo': '/media/movies/42.jpg',
        'video_src': 'https://cdn.example.com/42.m3u8',
        'full_url': 'https://example.com/movie/42',
        'view': 12,
        'tags': ['剧情', '测试'],
      },
      'related_videos': [
        {'vid': '43', 'title': '相关影片', 'photo': '/media/movies/43.jpg'},
      ],
      'originalManga': [
        {'id': '100', 'name': '原作漫画'},
      ],
    }, imageHost: 'https://img.example.com');

    expect(detail.video.id, '42');
    expect(detail.video.photo, 'https://img.example.com/media/movies/42.jpg');
    expect(detail.videoSrc, contains('.m3u8'));
    expect(detail.tags, ['剧情', '测试']);
    expect(detail.relatedVideos.single.id, '43');
    expect(detail.originalManga.single.id, '100');
  });
}
