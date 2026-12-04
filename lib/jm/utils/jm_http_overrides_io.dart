import 'dart:async';
import 'dart:io';

void configureJmProxyPlatform(String proxy) {
  final value = proxy.trim();
  if (value.isEmpty) return;
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return;
  final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);
  final parts = uri.userInfo.split(':');
  final credentials = parts.length >= 2
      ? HttpClientBasicCredentials(
          Uri.decodeComponent(parts[0]),
          Uri.decodeComponent(parts.sublist(1).join(':')),
        )
      : null;
  HttpOverrides.global = _JmProxyOverrides('${uri.host}:$port', credentials);
}

class _JmProxyOverrides extends HttpOverrides {
  _JmProxyOverrides(this.proxy, this.credentials);

  final String proxy;
  final HttpClientCredentials? credentials;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.findProxy = (_) => 'PROXY $proxy';
    if (credentials != null) {
      client.authenticateProxy = (host, port, scheme, realm) {
        client.addProxyCredentials(host, port, realm ?? '', credentials!);
        return Future<bool>.value(true);
      };
    }
    return client;
  }
}
