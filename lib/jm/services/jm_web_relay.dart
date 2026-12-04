import 'package:flutter/foundation.dart';

/// Optional same-origin/Worker relay used by the browser build.
///
/// The APP API requires custom request headers. Those headers trigger a CORS
/// preflight, and the upstream API does not allow `dearlicy.github.io` as an
/// origin. Native builds talk to the route directly; the Web build sends the
/// same request through a small allow-listed relay instead.
const String _jmWebRelay = String.fromEnvironment('JM_WEB_RELAY');

String get jmWebRelayBase => _jmWebRelay.trim().replaceAll(RegExp(r'/+$'), '');

bool get jmWebRelayConfigured => !kIsWeb || jmWebRelayBase.isNotEmpty;

const String jmWebRelayHelp =
    'Web 预览需要配置 CORS 中继。请按 docs/WEB_CORS_RELAY.md 部署 Worker，'
    '再在 GitHub Actions 仓库变量中设置 JM_WEB_RELAY_URL；'
    '本地开发可使用 --dart-define=JM_WEB_RELAY=http://127.0.0.1:8787。';

String jmRelayUrl(String url) {
  final value = url.trim();
  if (!kIsWeb || value.isEmpty || jmWebRelayBase.isEmpty) return value;
  final target = Uri.tryParse(value);
  if (target == null ||
      !target.hasScheme ||
      (target.scheme != 'http' && target.scheme != 'https')) {
    return value;
  }
  final relay = Uri.tryParse(jmWebRelayBase);
  if (relay == null || relay.host.isEmpty) return value;
  return relay
      .replace(
        queryParameters: {...relay.queryParameters, 'url': target.toString()},
      )
      .toString();
}

Uri jmRelayUri(Uri target) {
  if (!kIsWeb || jmWebRelayBase.isEmpty) return target;
  final relay = Uri.tryParse(jmWebRelayBase);
  if (relay == null || relay.host.isEmpty) return target;
  return relay.replace(
    queryParameters: {...relay.queryParameters, 'url': target.toString()},
  );
}
