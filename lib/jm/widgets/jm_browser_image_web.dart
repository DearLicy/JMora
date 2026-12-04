import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../services/jm_web_relay.dart';

/// A browser-native image surface.
///
/// `<img>` is not subject to the CORS rules that apply to `fetch`/XHR. This is
/// the same model Dramora uses for remote covers and avoids Flutter Web routing
/// every image through its XHR-backed image codec.
class JmBrowserImage extends StatefulWidget {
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
  State<JmBrowserImage> createState() => _JmBrowserImageState();
}

class _JmBrowserImageState extends State<JmBrowserImage> {
  static int _nextId = 0;

  late final String _viewType = 'jmora-browser-image-${_nextId++}';
  late web.HTMLImageElement _image;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _image = _createImage();
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (_) => _image);
  }

  @override
  void didUpdateWidget(covariant JmBrowserImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _failed = false;
      _image.remove();
      _image = _createImage();
      if (mounted) setState(() {});
    } else {
      _applyStyle();
    }
  }

  web.HTMLImageElement _createImage() {
    final image = web.document.createElement('img') as web.HTMLImageElement;
    image.referrerPolicy = 'no-referrer';
    image.alt = '';
    image.onLoad.listen((_) {
      if (!mounted) return;
      _image.style.opacity = '1';
      if (_failed) setState(() => _failed = false);
    });
    image.onError.listen((_) {
      if (!mounted) return;
      setState(() => _failed = true);
    });
    _applyStyle(image);
    image.src = jmRelayUrl(widget.url);
    return image;
  }

  void _applyStyle([web.HTMLImageElement? target]) {
    final image = target ?? _image;
    final radius = widget.borderRadius;
    final cssRadius = radius == null
        ? ''
        : 'border-radius:${radius.topLeft.x}px ${radius.topRight.x}px '
              '${radius.bottomRight.x}px ${radius.bottomLeft.x}px;';
    image.setAttribute(
      'style',
      'display:block;width:100%;height:100%;'
          'object-fit:${_objectFit(widget.fit)};object-position:center;'
          'pointer-events:none;user-select:none;opacity:0;'
          'transition:opacity 160ms ease;$cssRadius',
    );
  }

  @override
  Widget build(BuildContext context) {
    final fallback = widget.placeholder ?? const SizedBox.shrink();
    final loading = widget.loadingPlaceholder ?? fallback;
    final error = widget.errorPlaceholder ?? fallback;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_failed) error else loading,
        if (!_failed) HtmlElementView(viewType: _viewType),
      ],
    );
  }
}

String _objectFit(BoxFit fit) {
  return switch (fit) {
    BoxFit.contain => 'contain',
    BoxFit.cover => 'cover',
    BoxFit.fill => 'fill',
    BoxFit.fitWidth || BoxFit.fitHeight => 'contain',
    BoxFit.none => 'none',
    BoxFit.scaleDown => 'scale-down',
  };
}
