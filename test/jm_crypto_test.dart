import 'package:flutter_test/flutter_test.dart';
import 'package:jmora/jm/api/jm_api.dart';
import 'package:jmora/jm/api/jm_crypto.dart';

void main() {
  test('embedded host manifest decrypts', () {
    final json = JmCrypto.decryptHost(kJmFallbackHostCode);
    expect(json, contains('Server'));
    expect(json, contains('jm3_Server'));
  });

  test('api response decrypts with timestamp-derived key', () {
    const encoded = '0RppzmEhzwsZVS/6AyVd8h9xJ9uTAQ3EuycC1lJTOlU=';
    final decoded = JmCrypto.decryptApi(encoded, 1700000000);
    expect(decoded, '{"hello":"world"}');
  });
}
