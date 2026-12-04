import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/services/jm_update_service.dart';

void main() {
  test('version comparison handles tags and prereleases', () {
    expect(JmUpdateService.compareVersions('v0.3.1', '0.3.0'), greaterThan(0));
    expect(JmUpdateService.compareVersions('0.3.0+3', '0.3.0'), 0);
    expect(JmUpdateService.compareVersions('0.2.9', '0.3.0'), lessThan(0));
  });

  test('release asset selection keeps platform-specific downloads', () {
    final release = JmReleaseUpdate.fromJson({
      'tag_name': 'v0.3.1',
      'name': 'JMora 0.3.1',
      'body': '- 修复问题',
      'html_url': 'https://github.com/DearLicy/JMora/releases/tag/v0.3.1',
      'assets': [
        {
          'name': 'JMora-v0.3.1-android.apk',
          'browser_download_url': 'https://example.com/jmora.apk',
          'size': 1,
        },
        {
          'name': 'JMora-v0.3.1-web.zip',
          'browser_download_url': 'https://example.com/jmora.zip',
          'size': 1,
        },
      ],
    });

    expect(release.version, '0.3.1');
    expect(release.androidAsset?.name, 'JMora-v0.3.1-android.apk');
    expect(JmUpdateService.plainReleaseBody(release.body), '• 修复问题');
  });
}
