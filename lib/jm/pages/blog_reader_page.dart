import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../models/jm_extended_models.dart';
import '../models/jm_models.dart';
import '../services/jm_article_content.dart';
import '../services/jm_article_reader_store.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_pressable.dart';
import 'image_gallery_page.dart';

class JmBlogDetailPage extends StatefulWidget {
  const JmBlogDetailPage({
    super.key,
    required this.blog,
    this.resumeSavedPosition = true,
    this.galleryPreloadImages = true,
    this.store = const JmArticleReaderStore(),
  });

  final JmBlog blog;
  final bool resumeSavedPosition;
  final bool galleryPreloadImages;
  final JmArticleReaderStore store;

  @override
  State<JmBlogDetailPage> createState() => _JmBlogDetailPageState();
}

class _JmBlogDetailPageState extends State<JmBlogDetailPage>
    with WidgetsBindingObserver {
  late JmBlog _blog = widget.blog;
  late final ScrollController _scrollController;

  JmArticleReaderSettings _settings = const JmArticleReaderSettings();
  List<JmArticleBlock> _blocks = const [];
  List<String> _inlineImages = const [];
  bool _loading = true;
  bool _closing = false;
  bool _allowPop = false;
  String? _error;
  double _scrollProgress = 0;
  double _pendingRestoreFraction = 0;
  int _loadEpoch = 0;

  Timer? _saveTimer;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_bootstrap());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    unawaited(_saveProgressNow());
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(_saveProgressNow());
      unawaited(_rememberHistory());
    }
  }

  Future<void> _bootstrap() async {
    bool appIsDark;
    try {
      appIsDark = context.read<JmThemeController>().isDark;
    } catch (_) {
      appIsDark = Theme.of(context).brightness == Brightness.dark;
    }
    JmArticleReaderSettings? storedSettings;
    JmArticleReaderProgress? storedProgress;
    try {
      storedSettings = await widget.store.readSettings();
    } catch (_) {}
    if (widget.resumeSavedPosition) {
      try {
        storedProgress = await widget.store.readProgress(_blog.id);
      } catch (_) {}
    }
    if (!mounted) return;
    final initial = _parseBlog(_blog);
    setState(() {
      _settings =
          storedSettings ??
          JmArticleReaderSettings(
            theme: appIsDark ? JmArticleTheme.dark : JmArticleTheme.sepia,
          );
      _blocks = initial.blocks;
      _inlineImages = initial.images;
      _pendingRestoreFraction = storedProgress?.scrollFraction ?? 0;
      _loading = true;
    });
    await _loadFull();
  }

  _ParsedArticle _parseBlog(JmBlog blog) {
    final api = context.read<JmAppController>().api;
    final imageHost = api.imageHost.isNotEmpty
        ? api.imageHost
        : api.baseUrl.isNotEmpty
        ? api.baseUrl
        : 'https://${api.mainWebHost}';
    final blocks = JmArticleContentParser.parse(
      blog.contentHtml,
      imageHost: imageHost,
    );
    final images = blocks
        .whereType<JmArticleImageBlock>()
        .map((block) => block.url)
        .where((url) => url.isNotEmpty)
        .toList(growable: false);
    return _ParsedArticle(blocks: blocks, images: images);
  }

  Future<void> _loadFull({bool preservePosition = false}) async {
    final epoch = ++_loadEpoch;
    if (preservePosition) _pendingRestoreFraction = _currentScrollFraction();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final full = await context.read<JmAppController>().api.getBlog(_blog.id);
      if (!mounted || epoch != _loadEpoch) return;
      final merged = full.copyWith(
        title: full.title.isEmpty ? _blog.title : full.title,
        author: full.author.isEmpty ? _blog.author : full.author,
        avatar: full.avatar.isEmpty ? _blog.avatar : full.avatar,
        cover: full.cover.isEmpty ? _blog.cover : full.cover,
        category: full.category.isEmpty ? _blog.category : full.category,
        tags: full.tags.isEmpty ? _blog.tags : full.tags,
        contentHtml: full.plainContent.isEmpty
            ? _blog.contentHtml
            : full.contentHtml,
      );
      final parsed = _parseBlog(merged);
      setState(() {
        _blog = merged;
        _blocks = parsed.blocks;
        _inlineImages = parsed.images;
        _loading = false;
      });
      unawaited(_rememberHistory());
      _restoreScrollAfterLayout(_pendingRestoreFraction);
      _pendingRestoreFraction = 0;
      unawaited(_saveProgressNow());
    } catch (error) {
      if (!mounted || epoch != _loadEpoch) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
      if (_blocks.isNotEmpty) unawaited(_rememberHistory());
      _restoreScrollAfterLayout(_pendingRestoreFraction);
      _pendingRestoreFraction = 0;
    }
  }

  void _restoreScrollAfterLayout(double fraction) {
    final targetFraction = fraction.clamp(0, 1).toDouble();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scrollController.hasClients && targetFraction > 0) {
        final position = _scrollController.position;
        final target = position.maxScrollExtent * targetFraction;
        if (target > 0) {
          _scrollController.jumpTo(target.clamp(0, position.maxScrollExtent));
        }
      }
      _handleScroll();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _handleScroll();
        unawaited(_saveProgressNow());
      });
    });
  }

  void _handleScroll() {
    if (!mounted) return;
    final next = _currentScrollFraction();
    if ((next - _scrollProgress).abs() >= 0.002) {
      setState(() => _scrollProgress = next);
    }
    _saveTimer?.cancel();
    _saveTimer = Timer(
      const Duration(milliseconds: 520),
      () => unawaited(_saveProgressNow()),
    );
  }

  double _currentScrollFraction() {
    if (!_scrollController.hasClients) return _scrollProgress;
    final position = _scrollController.position;
    if (!position.hasContentDimensions || position.maxScrollExtent <= 0) {
      return _scrollProgress;
    }
    return (position.pixels / position.maxScrollExtent).clamp(0, 1).toDouble();
  }

  Future<void> _saveProgressNow() async {
    if (_blog.id.isEmpty) return;
    try {
      await widget.store.saveProgress(
        JmArticleReaderProgress(
          blogId: _blog.id,
          scrollFraction: _currentScrollFraction(),
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } catch (_) {}
  }

  Future<void> _rememberHistory() async {
    if (_blog.id.isEmpty) return;
    try {
      await context.read<JmAppController>().saveReadingEntry(
        JmReadingPosition(
          kind: JmReadingKind.article,
          albumId: _blog.id,
          readId: '',
          chapterTitle: '',
          albumTitle: _blog.title,
          coverUrl: _blog.cover,
          page: 1,
          progress: _currentScrollFraction(),
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } catch (_) {}
  }

  Future<void> _closeReader() async {
    if (_closing) return;
    _closing = true;
    _saveTimer?.cancel();
    await _saveProgressNow();
    await _rememberHistory();
    if (!mounted) return;
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _openSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (_) => _JmArticleSettingsSheet(
        initialSettings: _settings,
        palette: _palette,
        onChanged: (next) {
          if (!mounted) return;
          setState(() => _settings = next);
        },
        onCommitted: (next) {
          unawaited(widget.store.saveSettings(next));
        },
      ),
    );
  }

  Future<void> _openGallery(int inlineIndex) async {
    final images = <String>[
      if (_blog.cover.isNotEmpty) _blog.cover,
      ..._inlineImages,
    ];
    if (images.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmImageGalleryPage(
          images: images,
          initialIndex: (_blog.cover.isNotEmpty ? 1 : 0) + inlineIndex,
          title: _blog.title,
          preloadImages: widget.galleryPreloadImages,
        ),
      ),
    );
  }

  _JmArticlePalette get _palette => _JmArticlePalette.forTheme(_settings.theme);

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    final media = MediaQuery.of(context);
    final wide = media.size.width >= 900;
    final horizontal = wide
        ? ((media.size.width - 840).clamp(0.0, double.infinity) / 2) + 32
        : (media.size.width < 360 ? 20.0 : 24.0);
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_closeReader());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: palette.systemUiOverlayStyle,
        child: Scaffold(
          backgroundColor: palette.background,
          appBar: AppBar(
            backgroundColor: palette.background,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              key: const ValueKey('jm-article-back'),
              onPressed: _closeReader,
              tooltip: '返回',
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: palette.foreground,
                size: 19,
              ),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'JM 专栏',
                  style: TextStyle(
                    color: palette.foreground,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _blog.category.isEmpty ? '长文阅读' : _blog.category,
                  style: TextStyle(color: palette.muted, fontSize: 9.5),
                ),
              ],
            ),
            actions: [
              if (_loading && _blocks.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: palette.muted,
                      ),
                    ),
                  ),
                ),
              IconButton(
                key: const ValueKey('jm-article-refresh'),
                onPressed: _loading
                    ? null
                    : () => unawaited(_loadFull(preservePosition: true)),
                tooltip: '刷新',
                icon: Icon(
                  Icons.refresh_rounded,
                  color: palette.foreground,
                  size: 20,
                ),
              ),
              IconButton(
                key: const ValueKey('jm-article-settings'),
                onPressed: _openSettings,
                tooltip: '阅读设置',
                icon: Icon(
                  Icons.text_fields_rounded,
                  color: palette.foreground,
                  size: 20,
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(2.5),
              child: LinearProgressIndicator(
                key: const ValueKey('jm-article-reading-progress'),
                value: _scrollProgress.clamp(0, 1).toDouble(),
                minHeight: 2.5,
                backgroundColor: palette.softSurface,
                color: JmColors.accent,
              ),
            ),
          ),
          body: RefreshIndicator(
            color: JmColors.accent,
            onRefresh: () => _loadFull(preservePosition: true),
            child: SelectionArea(
              child: CustomScrollView(
                key: const ValueKey('jm-article-scroll'),
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontal,
                        8,
                        horizontal,
                        24,
                      ),
                      child: _JmArticleHeader(
                        blog: _blog,
                        palette: palette,
                        wide: wide,
                        onCoverTap: _blog.cover.isEmpty
                            ? null
                            : () => _openGallery(-1),
                      ),
                    ),
                  ),
                  if (_loading && _blocks.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          0,
                          horizontal,
                          36,
                        ),
                        child: _JmArticleSkeleton(palette: palette),
                      ),
                    )
                  else if (_error != null && _blocks.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          8,
                          horizontal,
                          30,
                        ),
                        child: _JmArticleState(
                          palette: palette,
                          icon: Icons.cloud_off_rounded,
                          title: '完整专栏没有加载成功',
                          message: _error!,
                          actionLabel: '重新加载',
                          onAction: _loadFull,
                        ),
                      ),
                    )
                  else if (_blocks.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          8,
                          horizontal,
                          30,
                        ),
                        child: _JmArticleState(
                          palette: palette,
                          icon: Icons.article_outlined,
                          title: '这篇专栏暂时没有正文',
                          message: '可以重新加载，或稍后返回列表查看其他内容。',
                          actionLabel: '重新加载',
                          onAction: _loadFull,
                        ),
                      ),
                    )
                  else ...[
                    if (_error != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            0,
                            horizontal,
                            20,
                          ),
                          child: _JmArticleLoadBanner(
                            palette: palette,
                            message: _error!,
                            onRetry: () => _loadFull(preservePosition: true),
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: horizontal),
                      sliver: SliverList.builder(
                        itemCount: _blocks.length,
                        itemBuilder: (context, index) {
                          final block = _blocks[index];
                          return switch (block) {
                            JmArticleTextBlock text => Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: Text(
                                '　　${text.text}',
                                key: ValueKey('jm-article-text-$index'),
                                textAlign: TextAlign.justify,
                                style: TextStyle(
                                  color: palette.foreground.withValues(
                                    alpha: 0.9,
                                  ),
                                  fontSize: _settings.fontSize,
                                  height: _settings.lineHeight,
                                  letterSpacing: 0.16,
                                ),
                              ),
                            ),
                            JmArticleImageBlock image => Padding(
                              padding: const EdgeInsets.only(bottom: 22),
                              child: _JmArticleImage(
                                key: ValueKey('jm-article-image-$index'),
                                image: image,
                                palette: palette,
                                onTap: () => _openGallery(
                                  _inlineImages.indexOf(image.url),
                                ),
                              ),
                            ),
                          };
                        },
                      ),
                    ),
                  ],
                  if (!_loading || _blocks.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          12,
                          horizontal,
                          48 + media.padding.bottom,
                        ),
                        child: _JmArticleFooter(blog: _blog, palette: palette),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ParsedArticle {
  const _ParsedArticle({required this.blocks, required this.images});

  final List<JmArticleBlock> blocks;
  final List<String> images;
}

class _JmArticlePalette {
  const _JmArticlePalette({
    required this.theme,
    required this.background,
    required this.foreground,
    required this.muted,
    required this.panel,
    required this.panelBorder,
    required this.softSurface,
  });

  final JmArticleTheme theme;
  final Color background;
  final Color foreground;
  final Color muted;
  final Color panel;
  final Color panelBorder;
  final Color softSurface;

  bool get isDark => theme == JmArticleTheme.dark;

  factory _JmArticlePalette.forTheme(JmArticleTheme theme) {
    return switch (theme) {
      JmArticleTheme.light => const _JmArticlePalette(
        theme: JmArticleTheme.light,
        background: Color(0xFFF7F7F5),
        foreground: Color(0xFF252525),
        muted: Color(0xFF727276),
        panel: Color(0xFAFFFFFF),
        panelBorder: Color(0xFFE5E5E1),
        softSurface: Color(0xFFECECE9),
      ),
      JmArticleTheme.sepia => const _JmArticlePalette(
        theme: JmArticleTheme.sepia,
        background: Color(0xFFF5EEDF),
        foreground: Color(0xFF3A3026),
        muted: Color(0xFF7C6F5D),
        panel: Color(0xFBFBF4E8),
        panelBorder: Color(0xFFE4D8C2),
        softSurface: Color(0xFFEBDFC9),
      ),
      JmArticleTheme.dark => const _JmArticlePalette(
        theme: JmArticleTheme.dark,
        background: Color(0xFF111113),
        foreground: Color(0xFFE9E5DC),
        muted: Color(0xFF9C9992),
        panel: Color(0xF51B1B1E),
        panelBorder: Color(0xFF303034),
        softSurface: Color(0xFF242427),
      ),
    };
  }

  SystemUiOverlayStyle get systemUiOverlayStyle => SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: background,
    systemNavigationBarIconBrightness: isDark
        ? Brightness.light
        : Brightness.dark,
    systemNavigationBarDividerColor: Colors.transparent,
  );
}

class _JmArticleHeader extends StatelessWidget {
  const _JmArticleHeader({
    required this.blog,
    required this.palette,
    required this.wide,
    required this.onCoverTap,
  });

  final JmBlog blog;
  final _JmArticlePalette palette;
  final bool wide;
  final VoidCallback? onCoverTap;

  @override
  Widget build(BuildContext context) {
    final textLength = blog.plainContent.length;
    final minutes = (textLength / 420).ceil().clamp(1, 99);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 7,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (blog.category.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: JmColors.accent.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  blog.category,
                  style: const TextStyle(
                    color: JmColors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            Text(
              '约 $minutes 分钟阅读',
              style: TextStyle(color: palette.muted, fontSize: 10),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          blog.title,
          key: const ValueKey('jm-article-title'),
          style: TextStyle(
            color: palette.foreground,
            fontSize: wide ? 36 : 29,
            height: 1.18,
            fontWeight: FontWeight.w900,
            letterSpacing: wide ? -0.9 : -0.6,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            ClipOval(
              child: SizedBox(
                width: 38,
                height: 38,
                child: blog.avatar.isEmpty
                    ? ColoredBox(
                        color: palette.softSurface,
                        child: Icon(
                          Icons.person_rounded,
                          color: palette.muted,
                          size: 19,
                        ),
                      )
                    : JmBrowserImage(
                        url: blog.avatar,
                        placeholder: ColoredBox(color: palette.softSurface),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    blog.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.foreground,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (blog.date.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      blog.date,
                      style: TextStyle(color: palette.muted, fontSize: 10),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (blog.cover.isNotEmpty) ...[
          const SizedBox(height: 24),
          JmPressable(
            key: const ValueKey('jm-article-cover'),
            onTap: onCoverTap,
            borderRadius: BorderRadius.circular(24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: wide ? 16 / 8.4 : 16 / 9.6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    JmBrowserImage(
                      url: blog.cover,
                      fit: BoxFit.cover,
                      placeholder: ColoredBox(color: palette.softSurface),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.54),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.fullscreen_rounded,
                              color: Colors.white,
                              size: 15,
                            ),
                            SizedBox(width: 4),
                            Text(
                              '全屏',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _JmArticleImage extends StatelessWidget {
  const _JmArticleImage({
    super.key,
    required this.image,
    required this.palette,
    required this.onTap,
  });

  final JmArticleImageBlock image;
  final _JmArticlePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: palette.softSurface),
              JmBrowserImage(
                url: image.url,
                fit: BoxFit.contain,
                placeholder: ColoredBox(color: palette.softSurface),
                errorPlaceholder: ColoredBox(
                  color: palette.softSurface,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: palette.muted,
                      size: 30,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.52),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Icon(
                    Icons.open_in_full_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JmArticleFooter extends StatelessWidget {
  const _JmArticleFooter({required this.blog, required this.palette});

  final JmBlog blog;
  final _JmArticlePalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (blog.tags.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: blog.tags
                .where((tag) => tag.isNotEmpty)
                .map((tag) => _ArticleTag(tag: tag, palette: palette))
                .toList(growable: false),
          ),
          const SizedBox(height: 20),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: palette.softSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.panelBorder, width: 0.8),
          ),
          child: Wrap(
            spacing: 22,
            runSpacing: 10,
            children: [
              _ArticleMetric(
                icon: Icons.visibility_outlined,
                value: blog.views,
                palette: palette,
              ),
              _ArticleMetric(
                icon: Icons.chat_bubble_outline_rounded,
                value: blog.comments,
                palette: palette,
              ),
              _ArticleMetric(
                icon: Icons.favorite_border_rounded,
                value: blog.likes,
                palette: palette,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ArticleTag extends StatelessWidget {
  const _ArticleTag({required this.tag, required this.palette});

  final String tag;
  final _JmArticlePalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.softSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.panelBorder, width: 0.8),
      ),
      child: Text(
        tag,
        style: TextStyle(
          color: palette.foreground.withValues(alpha: 0.72),
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ArticleMetric extends StatelessWidget {
  const _ArticleMetric({
    required this.icon,
    required this.value,
    required this.palette,
  });

  final IconData icon;
  final int value;
  final _JmArticlePalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: palette.muted),
        const SizedBox(width: 5),
        Text(
          '$value',
          style: TextStyle(
            color: palette.muted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _JmArticleSkeleton extends StatelessWidget {
  const _JmArticleSkeleton({required this.palette});

  final _JmArticlePalette palette;

  @override
  Widget build(BuildContext context) {
    Widget bone({required double width, required double height}) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: palette.softSurface,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    return Column(
      key: const ValueKey('jm-article-loading'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < 10; index++) ...[
          bone(width: index % 4 == 3 ? 210 : double.infinity, height: 12),
          SizedBox(height: index % 4 == 3 ? 26 : 13),
        ],
      ],
    );
  }
}

class _JmArticleState extends StatelessWidget {
  const _JmArticleState({
    required this.palette,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final _JmArticlePalette palette;
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.panelBorder, width: 0.8),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: palette.softSurface,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(icon, color: palette.muted, size: 29),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.foreground,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.muted,
              fontSize: 11.5,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 20),
          JmPressable(
            onTap: onAction,
            haptic: true,
            borderRadius: BorderRadius.circular(17),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              decoration: BoxDecoration(
                color: palette.foreground,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.refresh_rounded,
                    color: palette.background,
                    size: 18,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    actionLabel,
                    style: TextStyle(
                      color: palette.background,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JmArticleLoadBanner extends StatelessWidget {
  const _JmArticleLoadBanner({
    required this.palette,
    required this.message,
    required this.onRetry,
  });

  final _JmArticlePalette palette;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('jm-article-load-banner'),
      padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
      decoration: BoxDecoration(
        color: JmColors.accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: JmColors.accent.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: JmColors.accent,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '完整内容加载失败，当前显示列表预览：$message',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.foreground.withValues(alpha: 0.82),
                fontSize: 10.5,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: JmColors.accent),
            child: const Text('重试'),
          ),
        ],
      ),
    );
  }
}

class _JmArticleSettingsSheet extends StatefulWidget {
  const _JmArticleSettingsSheet({
    required this.initialSettings,
    required this.palette,
    required this.onChanged,
    required this.onCommitted,
  });

  final JmArticleReaderSettings initialSettings;
  final _JmArticlePalette palette;
  final ValueChanged<JmArticleReaderSettings> onChanged;
  final ValueChanged<JmArticleReaderSettings> onCommitted;

  @override
  State<_JmArticleSettingsSheet> createState() =>
      _JmArticleSettingsSheetState();
}

class _JmArticleSettingsSheetState extends State<_JmArticleSettingsSheet> {
  late JmArticleReaderSettings _settings = widget.initialSettings;

  void _change(JmArticleReaderSettings next, {bool commit = false}) {
    setState(() => _settings = next);
    widget.onChanged(next);
    if (commit) widget.onCommitted(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final previewPalette = _JmArticlePalette.forTheme(_settings.theme);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 680, maxHeight: maxHeight),
        child: Container(
          key: const ValueKey('jm-article-settings-sheet'),
          margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          decoration: BoxDecoration(
            color: palette.panel,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: palette.panelBorder, width: 0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 34,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              18 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.muted.withValues(alpha: 0.32),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '阅读设置',
                            style: TextStyle(
                              color: palette.foreground,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '长文排版会立即预览并自动保存',
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('jm-article-settings-close'),
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: '关闭设置',
                      icon: Icon(
                        Icons.close_rounded,
                        color: palette.muted,
                        size: 21,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '阅读主题',
                  style: TextStyle(
                    color: palette.foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    for (final item in const [
                      (theme: JmArticleTheme.light, label: '浅色'),
                      (theme: JmArticleTheme.sepia, label: '护眼'),
                      (theme: JmArticleTheme.dark, label: '深色'),
                    ]) ...[
                      if (item.theme != JmArticleTheme.light)
                        const SizedBox(width: 8),
                      Expanded(
                        child: _ArticleThemeChoice(
                          key: ValueKey('jm-article-theme-${item.theme.name}'),
                          palette: palette,
                          theme: item.theme,
                          label: item.label,
                          selected: _settings.theme == item.theme,
                          onTap: () => _change(
                            _settings.copyWith(theme: item.theme),
                            commit: true,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                _ArticleSettingsSlider(
                  palette: palette,
                  label: '字号',
                  valueLabel: '${_settings.fontSize.round()} px',
                  value: _settings.fontSize,
                  min: 14,
                  max: 26,
                  divisions: 12,
                  sliderKey: const ValueKey('jm-article-font-size'),
                  onChanged: (value) =>
                      _change(_settings.copyWith(fontSize: value)),
                  onChangeEnd: (value) => _change(
                    _settings.copyWith(fontSize: value),
                    commit: true,
                  ),
                ),
                const SizedBox(height: 10),
                _ArticleSettingsSlider(
                  palette: palette,
                  label: '行距',
                  valueLabel: _settings.lineHeight.toStringAsFixed(1),
                  value: _settings.lineHeight,
                  min: 1.5,
                  max: 2.3,
                  divisions: 8,
                  sliderKey: const ValueKey('jm-article-line-height'),
                  onChanged: (value) =>
                      _change(_settings.copyWith(lineHeight: value)),
                  onChangeEnd: (value) => _change(
                    _settings.copyWith(lineHeight: value),
                    commit: true,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: previewPalette.softSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: previewPalette.panelBorder),
                  ),
                  child: Text(
                    '　　风从窗边经过，长文停在刚才读到的地方。下一次打开时，阅读会从原位置继续。',
                    style: TextStyle(
                      color: previewPalette.foreground.withValues(alpha: 0.9),
                      fontSize: _settings.fontSize,
                      height: _settings.lineHeight,
                      letterSpacing: 0.16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArticleThemeChoice extends StatelessWidget {
  const _ArticleThemeChoice({
    super.key,
    required this.palette,
    required this.theme,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final _JmArticlePalette palette;
  final JmArticleTheme theme;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = _JmArticlePalette.forTheme(theme);
    return JmPressable(
      onTap: onTap,
      haptic: true,
      borderRadius: BorderRadius.circular(17),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: selected ? JmColors.accent : palette.panelBorder,
            width: selected ? 1.6 : 0.8,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 16,
                  height: 3,
                  decoration: BoxDecoration(
                    color: colors.foreground.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.foreground,
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArticleSettingsSlider extends StatelessWidget {
  const _ArticleSettingsSlider({
    required this.palette,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.sliderKey,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final _JmArticlePalette palette;
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final Key sliderKey;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: palette.foreground,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Text(
              valueLabel,
              style: TextStyle(
                color: palette.muted,
                fontSize: 10.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: palette.foreground,
            inactiveTrackColor: palette.softSurface,
            thumbColor: palette.foreground,
            overlayColor: JmColors.accent.withValues(alpha: 0.1),
            trackHeight: 3,
          ),
          child: Slider(
            key: sliderKey,
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ),
      ],
    );
  }
}
