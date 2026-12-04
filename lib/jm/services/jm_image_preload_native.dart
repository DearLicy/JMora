import 'package:flutter/material.dart';

import '../widgets/jm_image_headers.dart';
import 'jm_web_relay.dart';

Future<void> preloadJmImage(BuildContext context, String url) async {
  final value = url.trim();
  if (value.isEmpty) return;
  try {
    await precacheImage(
      NetworkImage(jmRelayUrl(value), headers: jmImageHeaders),
      context,
    );
  } catch (_) {
    // 预加载失败不阻塞当前页面，用户滚动到图片时仍会正常重试。
  }
}

Future<void> preloadJmImages(
  BuildContext context,
  Iterable<String> urls, {
  int limit = 10,
  int concurrency = 3,
}) async {
  final queue = urls.where((url) => url.trim().isNotEmpty).take(limit).toList();
  for (var index = 0; index < queue.length; index += concurrency) {
    await Future.wait(
      queue
          .skip(index)
          .take(concurrency)
          .map((url) => preloadJmImage(context, url)),
    );
  }
}
