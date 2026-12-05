import 'package:flutter/material.dart';

import '../services/jm_web_relay.dart';

/// A browser-native image surface.
///
/// Flutter's HTML-element strategy displays an `<img>` element when the CDN
/// does not return CORS headers. Flutter owns that platform view's lifecycle,
/// avoiding the stale composited layers produced by keeping one custom
/// `HtmlElementView` registered per cover while switching pages.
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
      filterQuality: filterQuality,
      // HTML images are the only reliable option when the upstream image CDN
      // does not send Access-Control-Allow-Origin. The engine owns the platform
      // view instead of the app creating a fresh view type for every cover.
      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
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
