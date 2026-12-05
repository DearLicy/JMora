import 'package:flutter/material.dart';

import '../services/jm_web_relay.dart';
import 'jm_image_headers.dart';

/// Cross-platform image loader.
///
/// Native builds use Flutter's image pipeline with the APP image headers. Web
/// overrides this file with a real `<img>` element so images are not fetched by
/// XHR and therefore do not require CORS headers from the image CDN.
class JmBrowserImage extends StatelessWidget {
  const JmBrowserImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.loadingPlaceholder,
    this.errorPlaceholder,
    this.borderRadius,
    this.filterQuality = FilterQuality.medium,
  });

  final String url;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? loadingPlaceholder;
  final Widget? errorPlaceholder;
  final BorderRadius? borderRadius;
  final FilterQuality filterQuality;

  @override
  Widget build(BuildContext context) {
    final fallback = placeholder ?? const SizedBox.shrink();
    final loading = loadingPlaceholder ?? fallback;
    final errorWidget = errorPlaceholder ?? fallback;
    if (url.trim().isEmpty) return fallback;
    final image = Image.network(
      jmRelayUrl(url),
      fit: fit,
      headers: jmImageHeaders,
      filterQuality: filterQuality,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) return child;
        return loading;
      },
      errorBuilder: (context, error, stackTrace) => errorWidget,
    );
    final radius = borderRadius;
    if (radius == null) return image;
    return ClipRRect(borderRadius: radius, child: image);
  }
}
