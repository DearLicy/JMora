import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'jm_web_relay.dart';

final List<web.HTMLImageElement> _warmImages = [];

Future<void> preloadJmImage(BuildContext context, String url) async {
  final value = url.trim();
  if (value.isEmpty) return;
  final image = web.document.createElement('img') as web.HTMLImageElement;
  image.referrerPolicy = 'no-referrer';
  image.alt = '';
  image.src = jmRelayUrl(value);
  _warmImages.add(image);
  while (_warmImages.length > 36) {
    _warmImages.removeAt(0);
  }
}

Future<void> preloadJmImages(
  BuildContext context,
  Iterable<String> urls, {
  int limit = 10,
  int concurrency = 3,
}) async {
  for (final url in urls.where((url) => url.trim().isNotEmpty).take(limit)) {
    await preloadJmImage(context, url);
  }
}
