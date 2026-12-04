import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../theme/jm_theme.dart';
import '../services/jm_web_relay.dart';
import 'jm_image_headers.dart';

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
  State<JmScrambledImage> createState() => _JmScrambledImageState();
}

class _JmScrambledImageState extends State<JmScrambledImage> {
  static final Map<String, Future<ui.Image>> _cache = {};
  Future<ui.Image>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant JmScrambledImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.scrambleId != widget.scrambleId) {
      _load();
    }
  }

  void _load() {
    final key = '${widget.url}|${widget.aid}|${widget.scrambleId}';
    _future = _cache.putIfAbsent(
      key,
      () => _decode(widget.url, widget.aid, widget.scrambleId),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ui.Image>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return RawImage(
            image: snapshot.data,
            fit: widget.fit,
            filterQuality: FilterQuality.medium,
          );
        }
        if (snapshot.hasError) {
          return AspectRatio(
            aspectRatio: 0.7,
            child: ColoredBox(
              color: Theme.of(context).brightness == Brightness.dark
                  ? JmColors.surfaceHigh
                  : const Color(0xFFEFEFF2),
              child: Center(
                child: Text(
                  '图片加载失败\n${_shortError(snapshot.error)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.5),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          );
        }
        return AspectRatio(
          aspectRatio: 0.7,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? JmColors.surfaceHigh
                  : const Color(0xFFEFEFF2),
            ),
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: JmColors.accent,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _shortError(Object? error) {
    final text = error?.toString() ?? '未知错误';
    return text.length > 90 ? '${text.substring(0, 90)}…' : text;
  }
}

Future<ui.Image> _decode(String url, String aid, String scrambleId) async {
  final response = await Dio(
    BaseOptions(
      responseType: ResponseType.bytes,
      connectTimeout: const Duration(seconds: 18),
      receiveTimeout: const Duration(seconds: 30),
      validateStatus: (status) => status != null && status < 500,
    ),
  ).get<List<int>>(jmRelayUrl(url), options: Options(headers: jmImageHeaders));
  final bytes = response.data;
  if (bytes == null || bytes.isEmpty) throw StateError('empty image');
  final codec = await ui.instantiateImageCodec(Uint8List.fromList(bytes));
  final frame = await codec.getNextFrame();
  final source = frame.image;
  final segments = _segmentCount(scrambleId, aid, url);
  if (segments <= 1) return source;

  final width = source.width;
  final height = source.height;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final over = height % segments;
  var move = height ~/ segments;
  for (var i = 0; i < segments; i++) {
    final ySource = height - move * (i + 1) - over;
    var yDestination = move * i;
    var copyHeight = move;
    if (i == 0) {
      copyHeight += over;
    } else {
      yDestination += over;
    }
    final sourceRect = Rect.fromLTWH(
      0,
      ySource.toDouble(),
      width.toDouble(),
      copyHeight.toDouble(),
    );
    final destinationRect = Rect.fromLTWH(
      0,
      yDestination.toDouble(),
      width.toDouble(),
      copyHeight.toDouble(),
    );
    canvas.drawImageRect(source, sourceRect, destinationRect, Paint());
  }
  final picture = recorder.endRecording();
  final decoded = await picture.toImage(width, height);
  source.dispose();
  return decoded;
}

int _segmentCount(String scrambleId, String aid, String url) {
  final scramble = int.tryParse(scrambleId) ?? 220980;
  final id = int.tryParse(aid) ?? 0;
  if (id < scramble) return 0;
  if (id < 268850) return 10;
  var x = id < 421926 ? 10 : 8;
  final path = Uri.tryParse(url)?.path ?? url;
  final filename = path.split('/').last.split('.').first;
  final digest = md5.convert('$id$filename'.codeUnits).toString();
  var number = digest.codeUnitAt(digest.length - 1) % x;
  number = number * 2 + 2;
  return number;
}
