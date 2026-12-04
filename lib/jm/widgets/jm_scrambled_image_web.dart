import 'dart:ui_web' as ui_web;

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../services/jm_web_relay.dart';

class JmScrambledImage extends StatefulWidget {
  const JmScrambledImage({
    super.key,
    required this.url,
    required this.aid,
    required this.scrambleId,
    this.fit = BoxFit.fitWidth,
  });

  final String url;
  final String aid;
  final String scrambleId;
  final BoxFit fit;

  @override
  State<JmScrambledImage> createState() => _JmScrambledImageWebState();
}

class _JmScrambledImageWebState extends State<JmScrambledImage> {
  static int _nextId = 0;

  late final String _viewType = 'jmora-scrambled-${_nextId++}';
  late web.HTMLDivElement _element;
  late web.HTMLImageElement _image;
  double _aspectRatio = 0.72;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _createElement();
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (_) => _element);
  }

  @override
  void didUpdateWidget(covariant JmScrambledImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.aid != widget.aid ||
        oldWidget.scrambleId != widget.scrambleId) {
      _createElement();
    }
  }

  void _createElement() {
    _element = web.document.createElement('div') as web.HTMLDivElement;
    _element.setAttribute('style', _baseStyle());
    final placeholder = web.document.createElement('div') as web.HTMLDivElement;
    placeholder.textContent = '正在加载画页';
    placeholder.setAttribute(
      'style',
      'position:absolute;inset:0;display:flex;align-items:center;'
          'justify-content:center;color:#8d8d93;font:12px sans-serif;'
          'background:#202024;',
    );
    _element.append(placeholder);

    _image = web.document.createElement('img') as web.HTMLImageElement;
    _image.src = jmRelayUrl(widget.url);
    _image.referrerPolicy = 'no-referrer';
    _image.onLoad.listen((_) {
      final width = _image.naturalWidth.toDouble();
      final height = _image.naturalHeight.toDouble();
      if (!mounted) return;
      if (width > 0 && height > 0) {
        _aspectRatio = width / height;
      }
      _initialized = true;
      _renderSegments();
      setState(() {});
    });
    _image.onError.listen((_) {
      if (!mounted) return;
      while (_element.firstChild != null) {
        _element.removeChild(_element.firstChild!);
      }
      final error = web.document.createElement('div') as web.HTMLDivElement;
      error.textContent = '图片加载失败';
      error.setAttribute(
        'style',
        'position:absolute;inset:0;display:flex;align-items:center;'
            'justify-content:center;color:#8d8d93;font:12px sans-serif;'
            'background:#202024;',
      );
      _element.append(error);
    });
    if (mounted) setState(() {});
  }

  void _renderSegments() {
    while (_element.firstChild != null) {
      _element.removeChild(_element.firstChild!);
    }
    _element.setAttribute('style', '$_baseStyle()aspect-ratio:$_aspectRatio;');
    final segments = _segmentCount(widget.scrambleId, widget.aid, widget.url);
    if (segments <= 1) {
      _styleImage(_image, width: '100%', height: '100%', top: '0');
      _element.append(_image);
      return;
    }
    for (var index = 0; index < segments; index++) {
      final wrapper = web.document.createElement('div') as web.HTMLDivElement;
      wrapper.setAttribute(
        'style',
        'position:absolute;left:0;right:0;'
            'top:${index * 100 / segments}%;'
            'height:${100 / segments}%;overflow:hidden;',
      );
      final image =
          index == 0
                ? _image
                : (web.document.createElement('img') as web.HTMLImageElement)
            ..src = jmRelayUrl(widget.url)
            ..referrerPolicy = 'no-referrer';
      _styleImage(
        image,
        width: '100%',
        height: '${segments * 100}%',
        top: '${-(segments - index - 1) * 100}%',
      );
      wrapper.append(image);
      _element.append(wrapper);
    }
  }

  void _styleImage(
    web.HTMLImageElement image, {
    required String width,
    required String height,
    required String top,
  }) {
    image.setAttribute(
      'style',
      'position:absolute;left:0;width:$width;height:$height;top:$top;'
          'object-fit:fill;user-select:none;pointer-events:none;',
    );
  }

  String _baseStyle() =>
      'position:relative;width:100%;height:100%;overflow:hidden;'
      'background:#202024;';

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return AspectRatio(
        aspectRatio: _aspectRatio,
        child: HtmlElementView(viewType: _viewType),
      );
    }
    return AspectRatio(
      aspectRatio: _aspectRatio,
      child: HtmlElementView(viewType: _viewType),
    );
  }
}

int _segmentCount(String scrambleId, String aid, String url) {
  final scramble = int.tryParse(scrambleId) ?? 220980;
  final id = int.tryParse(aid) ?? 0;
  if (id < scramble) return 0;
  if (id < 268850) return 10;
  final x = id < 421926 ? 10 : 8;
  final path = Uri.tryParse(url)?.path ?? url;
  final filename = path.split('/').last.split('.').first;
  final digest = md5.convert('$id$filename'.codeUnits).toString();
  final number = digest.codeUnitAt(digest.length - 1) % x;
  return number * 2 + 2;
}
