import 'jm_http_overrides_stub.dart'
    if (dart.library.io) 'jm_http_overrides_io.dart';

const String jmProxy = String.fromEnvironment('JM_PROXY');

void configureJmProxy() => configureJmProxyPlatform(jmProxy);
