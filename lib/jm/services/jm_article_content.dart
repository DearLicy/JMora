import '../models/jm_extended_models.dart';

sealed class JmArticleBlock {
  const JmArticleBlock();
}

class JmArticleTextBlock extends JmArticleBlock {
  const JmArticleTextBlock(this.text);

  final String text;
}

class JmArticleImageBlock extends JmArticleBlock {
  const JmArticleImageBlock({required this.url, this.alt = ''});

  final String url;
  final String alt;
}

abstract final class JmArticleContentParser {
  static final _imageTag = RegExp(
    r'<img\b[^>]*>',
    caseSensitive: false,
    multiLine: true,
  );

  static List<JmArticleBlock> parse(String html, {String imageHost = ''}) {
    final source = html
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(
          RegExp(
            r'<script\b[^>]*>.*?</script\s*>',
            caseSensitive: false,
            multiLine: true,
            dotAll: true,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'<style\b[^>]*>.*?</style\s*>',
            caseSensitive: false,
            multiLine: true,
            dotAll: true,
          ),
          '',
        )
        .replaceAll(RegExp(r'<!--.*?-->', multiLine: true, dotAll: true), '');
    if (source.trim().isEmpty) return const [];

    final blocks = <JmArticleBlock>[];
    var cursor = 0;
    String? previousImage;
    for (final match in _imageTag.allMatches(source)) {
      _appendTextBlocks(blocks, source.substring(cursor, match.start));
      final image = _imageFromTag(match.group(0) ?? '', imageHost);
      if (image != null && image.url != previousImage) {
        blocks.add(image);
        previousImage = image.url;
      }
      cursor = match.end;
    }
    _appendTextBlocks(blocks, source.substring(cursor));
    return blocks;
  }

  static void _appendTextBlocks(List<JmArticleBlock> blocks, String html) {
    final text = jmPlainHtml(html);
    if (text.isEmpty) return;
    for (final raw in text.split(RegExp(r'\n+'))) {
      final paragraph = raw.trim();
      if (paragraph.isNotEmpty) blocks.add(JmArticleTextBlock(paragraph));
    }
  }

  static JmArticleImageBlock? _imageFromTag(String tag, String imageHost) {
    final rawUrl =
        _attribute(tag, 'data-src') ??
        _attribute(tag, 'data-original') ??
        _attribute(tag, 'data-lazy-src') ??
        _attribute(tag, 'src');
    if (rawUrl == null) return null;
    final source = jmPlainHtml(rawUrl);
    if (source.isEmpty || source.startsWith('data:')) return null;
    final sourceUri = Uri.tryParse(source);
    if (sourceUri != null &&
        sourceUri.hasScheme &&
        sourceUri.scheme != 'http' &&
        sourceUri.scheme != 'https') {
      return null;
    }
    final url = _resolveImageUrl(source, imageHost);
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return JmArticleImageBlock(
      url: url,
      alt: jmPlainHtml(_attribute(tag, 'alt') ?? ''),
    );
  }

  static String? _attribute(String tag, String name) {
    final match = RegExp(
      '(?:^|\\s)$name\\s*=\\s*(["\\\'])(.*?)\\1',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch(tag);
    final value = match?.group(2)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  static String _resolveImageUrl(String source, String imageHost) {
    final value = source.trim();
    if (value.startsWith('//')) return 'https:$value';
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    var host = imageHost.trim().replaceAll(RegExp(r'/+$'), '');
    if (host.isEmpty) return value;
    if (!host.contains('://')) host = 'https://$host';
    return jmResolveAssetUrl(value, host);
  }
}
