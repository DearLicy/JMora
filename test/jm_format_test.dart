import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/utils/jm_format.dart';

void main() {
  test('media URLs are upgraded to HTTPS for secure web playback', () {
    expect(
      jmSecureMediaUrl('http://cdn.example.com/video/index.m3u8?e=1&st=token'),
      'https://cdn.example.com/video/index.m3u8?e=1&st=token',
    );
    expect(
      jmSecureMediaUrl('https://cdn.example.com/video/index.m3u8'),
      'https://cdn.example.com/video/index.m3u8',
    );
    expect(
      jmSecureMediaUrl('blob:https://example.com/id'),
      'blob:https://example.com/id',
    );
  });
}
