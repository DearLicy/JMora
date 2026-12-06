import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../models/jm_extended_models.dart';
import '../models/jm_models.dart';
import '../services/jm_novel_reader_store.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';

class JmNovelReaderPage extends StatefulWidget {
  const JmNovelReaderPage({
    super.key,
    required this.novel,
    required this.initialChapterIndex,
    this.resumeSavedPosition = false,
    this.store = const JmNovelReaderStore(),
  });

  final JmNovelDetail novel;
  final int initialChapterIndex;
  final bool resumeSavedPosition;
  final JmNovelReaderStore store;

  @override
  State<JmNovelReaderPage> createState() => _JmNovelReaderPageState();
}

class _JmNovelReaderPageState extends State<JmNovelReaderPage>
    with WidgetsBindingObserver {
  late int _index;
  late final ScrollController _scrollController;

  JmNovelChapterContent? _content;
  List<String> _paragraphs = const [];
  JmNovelReaderSettings _settings = const JmNovelReaderSettings();
  bool _loading = true;
  String? _error;
  bool _controlsVisible = true;
  bool _closing = false;
  bool _allowPop = false;
  double _scrollProgress = 0;
  double _pendingRestoreFraction = 0;
  int _loadEpoch = 0;
  int? _activePointer;
  Offset? _pointerDownPosition;
  DateTime? _pointerDownAt;
  bool _pointerMoved = false;

  Timer? _saveTimer;
  Timer? _hideTimer;

  List<JmNovelChapter> get _chapters => widget.novel.chapters;

  JmNovelChapter? get _chapter {
    if (_chapters.isEmpty || _index < 0 || _index >= _chapters.length) {
      return null;
    }
    return _chapters[_index];
  }

  @override
  void initState() {
    super.initState();
    _index = _chapters.isEmpty
        ? 0
        : widget.initialChapterIndex.clamp(0, _chapters.length - 1);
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
    _hideTimer?.cancel();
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
    JmNovelReaderSettings? storedSettings;
    JmNovelReaderProgress? storedProgress;
    try {
      storedSettings = await widget.store.readSettings();
    } catch (_) {}
    if (widget.resumeSavedPosition) {
      try {
        storedProgress = await widget.store.readProgress(widget.novel.id);
      } catch (_) {}
    }
    if (!mounted) return;

    _settings =
        storedSettings ??
        JmNovelReaderSettings(
          theme: appIsDark ? JmNovelReaderTheme.dark : JmNovelReaderTheme.sepia,
        );
    if (storedProgress != null && _chapters.isNotEmpty) {
      final chapterIndex = _chapterIndexFor(storedProgress);
      if (chapterIndex >= 0 && !_chapters[chapterIndex].locked) {
        _index = chapterIndex;
        _pendingRestoreFraction = storedProgress.scrollFraction;
      }
    }
    setState(() {});
    await _load();
  }

  int _chapterIndexFor(JmNovelReaderProgress progress) {
    for (var index = 0; index < _chapters.length; index++) {
      if (_chapters[index].id == progress.chapterId) return index;
    }
    if (progress.chapterIndex >= 0 &&
        progress.chapterIndex < _chapters.length &&
        _chapters[progress.chapterIndex].id == progress.chapterId) {
      return progress.chapterIndex;
    }
    return -1;
  }

  Future<void> _load() async {
    final chapter = _chapter;
    if (chapter == null) {
      setState(() {
        _loading = false;
        _error = null;
        _content = null;
        _paragraphs = const [];
      });
      return;
    }
    if (chapter.locked) {
      setState(() {
        _loading = false;
        _content = null;
        _paragraphs = const [];
        _error = chapter.needLogin ? '本章需要登录官方账号后才能阅读' : '本章需要先在官方渠道购买后才能阅读';
      });
      return;
    }

    final epoch = ++_loadEpoch;
    _hideTimer?.cancel();
    setState(() {
      _loading = true;
      _error = null;
      _controlsVisible = true;
    });
    try {
      final content = await context.read<JmAppController>().api.getNovelChapter(
        novelId: widget.novel.id,
        chapterId: chapter.id,
      );
      if (!mounted || epoch != _loadEpoch) return;
      final paragraphs = _novelParagraphs(content.plainText);
      setState(() {
        _content = content;
        _paragraphs = paragraphs;
        _loading = false;
        _scrollProgress = 0;
      });
      unawaited(_rememberHistory());
      _restoreScrollPositionAfterLayout();
      _scheduleHide();
    } catch (error) {
      if (!mounted || epoch != _loadEpoch) return;
      setState(() {
        _loading = false;
        _content = null;
        _paragraphs = const [];
        _error = error.toString();
      });
    }
  }

  void _restoreScrollPositionAfterLayout() {
    final fraction = _pendingRestoreFraction.clamp(0, 1).toDouble();
    _pendingRestoreFraction = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scrollController.hasClients) {
        final position = _scrollController.position;
        final target = position.maxScrollExtent * fraction;
        if (target > 0) {
          _scrollController.jumpTo(target.clamp(0, position.maxScrollExtent));
        }
      }
      _handleScroll();
      unawaited(_saveProgressNow());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _handleScroll();
        unawaited(_saveProgressNow());
      });
    });
  }

  Future<void> _saveProgressNow() async {
    final chapter = _chapter;
    if (chapter == null || chapter.id.isEmpty || widget.novel.id.isEmpty) {
      return;
    }
    final fraction = _currentScrollFraction();
    try {
      await widget.store.saveProgress(
        JmNovelReaderProgress(
          novelId: widget.novel.id,
          chapterId: chapter.id,
          chapterIndex: _index,
          scrollFraction: fraction,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } catch (_) {}
  }

  Future<void> _rememberHistory() async {
    final chapter = _chapter;
    if (chapter == null || chapter.id.isEmpty || widget.novel.id.isEmpty) {
      return;
    }
    try {
      await context.read<JmAppController>().saveReadingEntry(
        JmReadingPosition(
          kind: JmReadingKind.novel,
          albumId: widget.novel.id,
          readId: chapter.id,
          chapterTitle: chapter.title,
          albumTitle: widget.novel.title,
          coverUrl: widget.novel.cover,
          page: _index + 1,
          progress: _currentScrollFraction(),
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } catch (_) {}
  }

  double _currentScrollFraction() {
    if (!_scrollController.hasClients) return _scrollProgress;
    final position = _scrollController.position;
    if (!position.hasContentDimensions || position.maxScrollExtent <= 0) {
      return _scrollProgress;
    }
    return (position.pixels / position.maxScrollExtent).clamp(0, 1).toDouble();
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
    if (_controlsVisible) _scheduleHide();
  }

  Future<void> _switchChapter(int next) async {
    if (_chapters.isEmpty || next < 0 || next >= _chapters.length) return;
    if (next == _index) return;
    final chapter = _chapters[next];
    if (chapter.locked) {
      showJmMessage(
        context,
        chapter.needLogin ? '该章节需要登录官方账号' : '该章节需要在官方渠道购买后阅读',
        error: true,
      );
      return;
    }
    _saveTimer?.cancel();
    await _saveProgressNow();
    if (!mounted) return;
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    setState(() {
      _index = next;
      _content = null;
      _paragraphs = const [];
      _scrollProgress = 0;
      _pendingRestoreFraction = 0;
    });
    await _load();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (!_controlsVisible || _loading || _error != null) return;
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _controlsVisible && !_loading && _error == null) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _toggleControls() {
    _hideTimer?.cancel();
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  Future<void> _closeReader() async {
    if (_closing) return;
    _closing = true;
    _hideTimer?.cancel();
    _saveTimer?.cancel();
    await _saveProgressNow();
    await _rememberHistory();
    if (!mounted) return;
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _openCatalog() async {
    if (_chapters.isEmpty) return;
    _hideTimer?.cancel();
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (_) => _JmNovelCatalogSheet(
        novelTitle: widget.novel.title,
        chapters: _chapters,
        currentIndex: _index,
        palette: _palette,
      ),
    );
    if (!mounted) return;
    _scheduleHide();
    if (selected != null) await _switchChapter(selected);
  }

  Future<void> _openSettings() async {
    _hideTimer?.cancel();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (sheetContext) => _JmNovelSettingsSheet(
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
    if (!mounted) return;
    _scheduleHide();
  }

  _JmNovelPalette get _palette => _JmNovelPalette.forTheme(_settings.theme);

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 900;
    final chapter = _chapter;
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_closeReader());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: palette.systemUiOverlayStyle,
        child: Scaffold(
          backgroundColor: palette.background,
          body: Stack(
            children: [
              Positioned.fill(
                child: _buildContentBody(context, palette, wide: wide),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _NovelReaderTopPanel(
                  visible: _controlsVisible,
                  palette: palette,
                  wide: wide,
                  novelTitle: widget.novel.title,
                  chapterTitle: chapter?.title ?? '暂无可读章节',
                  chapterPosition: _chapters.isEmpty
                      ? ''
                      : '${_index + 1} / ${_chapters.length}',
                  onBack: _closeReader,
                  onCatalog: _openCatalog,
                  onSettings: _openSettings,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _NovelReaderBottomPanel(
                  visible: _controlsVisible && !_loading,
                  palette: palette,
                  wide: wide,
                  chapterTitle: chapter?.title ?? '',
                  chapterIndex: _index,
                  chapterCount: _chapters.length,
                  progress: _scrollProgress,
                  onPrevious: _index > 0
                      ? () => _switchChapter(_index - 1)
                      : null,
                  onCatalog: _chapters.isEmpty ? null : _openCatalog,
                  onNext: _index + 1 < _chapters.length
                      ? () => _switchChapter(_index + 1)
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContentBody(
    BuildContext context,
    _JmNovelPalette palette, {
    required bool wide,
  }) {
    if (_loading) {
      return _NovelReaderLoading(palette: palette, wide: wide);
    }
    if (_error != null) {
      return _NovelReaderStateView(
        palette: palette,
        icon: Icons.cloud_off_rounded,
        title: '章节没有加载成功',
        message: _error!,
        actions: [
          _NovelReaderStateAction(
            key: const ValueKey('jm-novel-reader-retry'),
            label: '重新加载',
            icon: Icons.refresh_rounded,
            primary: true,
            onTap: _load,
          ),
          if (_chapters.isNotEmpty)
            _NovelReaderStateAction(
              key: const ValueKey('jm-novel-reader-error-catalog'),
              label: '打开目录',
              icon: Icons.menu_book_rounded,
              onTap: _openCatalog,
            ),
        ],
      );
    }
    if (_paragraphs.isEmpty) {
      return _NovelReaderStateView(
        palette: palette,
        icon: Icons.article_outlined,
        title: '这一章暂时没有正文',
        message: '可以重新加载，或从目录切换到其他章节。',
        actions: [
          _NovelReaderStateAction(
            key: const ValueKey('jm-novel-reader-empty-retry'),
            label: '重新加载',
            icon: Icons.refresh_rounded,
            primary: true,
            onTap: _load,
          ),
          if (_chapters.length > 1)
            _NovelReaderStateAction(
              key: const ValueKey('jm-novel-reader-empty-catalog'),
              label: '打开目录',
              icon: Icons.menu_book_rounded,
              onTap: _openCatalog,
            ),
        ],
      );
    }

    final media = MediaQuery.of(context);
    final horizontal = wide
        ? ((media.size.width - 860).clamp(0.0, double.infinity) / 2) + 48
        : (media.size.width < 360 ? 20.0 : 24.0);
    final topPadding = media.padding.top + (wide ? 92 : 84);
    final bottomPadding = media.padding.bottom + (wide ? 116 : 126);
    return Listener(
      key: const ValueKey('jm-novel-reader-content'),
      behavior: HitTestBehavior.translucent,
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerUp: _handlePointerUp,
      onPointerCancel: _handlePointerCancel,
      child: SelectionArea(
        child: CustomScrollView(
          key: const ValueKey('jm-novel-reader-scroll'),
          controller: _scrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontal,
                topPadding,
                horizontal,
                bottomPadding,
              ),
              sliver: SliverList.builder(
                itemCount: _paragraphs.length + 2,
                itemBuilder: (context, itemIndex) {
                  if (itemIndex == 0) {
                    return _NovelReaderChapterHeader(
                      title: _content?.title.isNotEmpty == true
                          ? _content!.title
                          : _chapter?.title ?? '',
                      chapterPosition: '${_index + 1} / ${_chapters.length}',
                      palette: palette,
                    );
                  }
                  if (itemIndex <= _paragraphs.length) {
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: _settings.paragraphSpacing,
                      ),
                      child: Text(
                        '　　${_paragraphs[itemIndex - 1]}',
                        textAlign: TextAlign.justify,
                        style: TextStyle(
                          color: palette.foreground.withValues(alpha: 0.9),
                          fontSize: _settings.fontSize,
                          height: _settings.lineHeight,
                          letterSpacing: 0.18,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    );
                  }
                  return _NovelReaderChapterEnd(
                    palette: palette,
                    hasPrevious: _index > 0,
                    hasNext: _index + 1 < _chapters.length,
                    onPrevious: () => _switchChapter(_index - 1),
                    onNext: () => _switchChapter(_index + 1),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    _pointerDownPosition = event.position;
    _pointerDownAt = DateTime.now();
    _pointerMoved = false;
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer) return;
    final origin = _pointerDownPosition;
    if (origin != null && (event.position - origin).distance > 8) {
      _pointerMoved = true;
    }
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (event.pointer != _activePointer) return;
    final startedAt = _pointerDownAt;
    final shouldToggle =
        !_pointerMoved &&
        startedAt != null &&
        DateTime.now().difference(startedAt) <
            const Duration(milliseconds: 420);
    _resetPointerTracking();
    if (shouldToggle) _toggleControls();
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer == _activePointer) _resetPointerTracking();
  }

  void _resetPointerTracking() {
    _activePointer = null;
    _pointerDownPosition = null;
    _pointerDownAt = null;
    _pointerMoved = false;
  }
}

class _JmNovelPalette {
  const _JmNovelPalette({
    required this.theme,
    required this.background,
    required this.foreground,
    required this.muted,
    required this.panel,
    required this.panelBorder,
    required this.softSurface,
  });

  final JmNovelReaderTheme theme;
  final Color background;
  final Color foreground;
  final Color muted;
  final Color panel;
  final Color panelBorder;
  final Color softSurface;

  bool get isDark => theme == JmNovelReaderTheme.dark;

  factory _JmNovelPalette.forTheme(JmNovelReaderTheme theme) {
    return switch (theme) {
      JmNovelReaderTheme.light => const _JmNovelPalette(
        theme: JmNovelReaderTheme.light,
        background: Color(0xFFF7F7F5),
        foreground: Color(0xFF252525),
        muted: Color(0xFF727276),
        panel: Color(0xFAFFFFFF),
        panelBorder: Color(0xFFE7E7E3),
        softSurface: Color(0xFFECECE9),
      ),
      JmNovelReaderTheme.sepia => const _JmNovelPalette(
        theme: JmNovelReaderTheme.sepia,
        background: Color(0xFFF2E8D5),
        foreground: Color(0xFF3B3025),
        muted: Color(0xFF7C6F5D),
        panel: Color(0xFBFBF4E8),
        panelBorder: Color(0xFFE3D5BE),
        softSurface: Color(0xFFE9DDC8),
      ),
      JmNovelReaderTheme.dark => const _JmNovelPalette(
        theme: JmNovelReaderTheme.dark,
        background: Color(0xFF101012),
        foreground: Color(0xFFE8E4DC),
        muted: Color(0xFF9A9892),
        panel: Color(0xF51A1A1D),
        panelBorder: Color(0xFF303034),
        softSurface: Color(0xFF232326),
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

class _NovelReaderTopPanel extends StatelessWidget {
  const _NovelReaderTopPanel({
    required this.visible,
    required this.palette,
    required this.wide,
    required this.novelTitle,
    required this.chapterTitle,
    required this.chapterPosition,
    required this.onBack,
    required this.onCatalog,
    required this.onSettings,
  });

  final bool visible;
  final _JmNovelPalette palette;
  final bool wide;
  final String novelTitle;
  final String chapterTitle;
  final String chapterPosition;
  final VoidCallback onBack;
  final VoidCallback onCatalog;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, -1.02),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          key: const ValueKey('jm-novel-reader-top-opacity'),
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: SafeArea(
            bottom: false,
            minimum: EdgeInsets.fromLTRB(wide ? 20 : 10, 6, wide ? 20 : 10, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Container(
                  decoration: BoxDecoration(
                    color: palette.panel,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: palette.panelBorder, width: 0.8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: palette.isDark ? 0.3 : 0.12,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('jm-novel-reader-back'),
                        onPressed: onBack,
                        tooltip: '返回',
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: palette.foreground,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              novelTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.foreground,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              chapterPosition.isEmpty
                                  ? chapterTitle
                                  : '$chapterPosition · $chapterTitle',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.muted,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('jm-novel-reader-catalog'),
                        onPressed: onCatalog,
                        tooltip: '目录',
                        icon: Icon(
                          Icons.format_list_bulleted_rounded,
                          color: palette.foreground,
                          size: 20,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('jm-novel-reader-settings'),
                        onPressed: onSettings,
                        tooltip: '阅读设置',
                        icon: Icon(
                          Icons.text_fields_rounded,
                          color: palette.foreground,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NovelReaderBottomPanel extends StatelessWidget {
  const _NovelReaderBottomPanel({
    required this.visible,
    required this.palette,
    required this.wide,
    required this.chapterTitle,
    required this.chapterIndex,
    required this.chapterCount,
    required this.progress,
    required this.onPrevious,
    required this.onCatalog,
    required this.onNext,
  });

  final bool visible;
  final _JmNovelPalette palette;
  final bool wide;
  final String chapterTitle;
  final int chapterIndex;
  final int chapterCount;
  final double progress;
  final VoidCallback? onPrevious;
  final VoidCallback? onCatalog;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0).toDouble();
    final percent = (clamped * 100).round();
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 1.06),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          key: const ValueKey('jm-novel-reader-bottom-opacity'),
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: SafeArea(
            top: false,
            minimum: EdgeInsets.fromLTRB(wide ? 20 : 10, 0, wide ? 20 : 10, 6),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Container(
                  key: const ValueKey('jm-novel-reader-bottom-panel'),
                  decoration: BoxDecoration(
                    color: palette.panel,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: palette.panelBorder, width: 0.8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: palette.isDark ? 0.3 : 0.12,
                        ),
                        blurRadius: 26,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LinearProgressIndicator(
                        key: const ValueKey('jm-novel-reader-progress'),
                        value: clamped,
                        minHeight: 2.5,
                        backgroundColor: palette.softSurface,
                        color: JmColors.accent,
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 18 : 14,
                          9,
                          wide ? 18 : 14,
                          8,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                chapterTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.foreground.withValues(
                                    alpha: 0.82,
                                  ),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              chapterCount <= 0
                                  ? '--'
                                  : '${chapterIndex + 1} / $chapterCount',
                              style: TextStyle(
                                color: palette.muted,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 37,
                              child: Text(
                                '$percent%',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 10,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(
                        height: 0.8,
                        thickness: 0.8,
                        color: palette.panelBorder,
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 12 : 8,
                          5,
                          wide ? 12 : 8,
                          7,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _NovelReaderNavAction(
                                key: const ValueKey('jm-novel-reader-prev'),
                                palette: palette,
                                icon: Icons.chevron_left_rounded,
                                label: '上一章',
                                onTap: onPrevious,
                              ),
                            ),
                            Expanded(
                              child: _NovelReaderNavAction(
                                key: const ValueKey(
                                  'jm-novel-reader-catalog-bottom',
                                ),
                                palette: palette,
                                icon: Icons.menu_book_rounded,
                                label: '目录',
                                onTap: onCatalog,
                              ),
                            ),
                            Expanded(
                              child: _NovelReaderNavAction(
                                key: const ValueKey('jm-novel-reader-next'),
                                palette: palette,
                                icon: Icons.chevron_right_rounded,
                                label: '下一章',
                                onTap: onNext,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NovelReaderNavAction extends StatelessWidget {
  const _NovelReaderNavAction({
    super.key,
    required this.palette,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final _JmNovelPalette palette;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final color = enabled
        ? palette.foreground
        : palette.muted.withValues(alpha: 0.35);
    return JmPressable(
      onTap: onTap,
      haptic: enabled,
      borderRadius: BorderRadius.circular(16),
      semanticLabel: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 19),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NovelReaderChapterHeader extends StatelessWidget {
  const _NovelReaderChapterHeader({
    required this.title,
    required this.chapterPosition,
    required this.palette,
  });

  final String title;
  final String chapterPosition;
  final _JmNovelPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: JmColors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '第 $chapterPosition 章',
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            key: const ValueKey('jm-novel-reader-chapter-title'),
            style: TextStyle(
              color: palette.foreground,
              fontSize: 25,
              height: 1.28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 22),
          Divider(height: 0.8, thickness: 0.8, color: palette.panelBorder),
          const SizedBox(height: 26),
        ],
      ),
    );
  }
}

class _NovelReaderChapterEnd extends StatelessWidget {
  const _NovelReaderChapterEnd({
    required this.palette,
    required this.hasPrevious,
    required this.hasNext,
    required this.onPrevious,
    required this.onNext,
  });

  final _JmNovelPalette palette;
  final bool hasPrevious;
  final bool hasNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 30, bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Divider(color: palette.panelBorder)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  '本章完',
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                  ),
                ),
              ),
              Expanded(child: Divider(color: palette.panelBorder)),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _NovelReaderEndAction(
                  palette: palette,
                  icon: Icons.chevron_left_rounded,
                  label: '上一章',
                  onTap: hasPrevious ? onPrevious : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _NovelReaderEndAction(
                  palette: palette,
                  icon: Icons.chevron_right_rounded,
                  label: hasNext ? '下一章' : '已是最后一章',
                  onTap: hasNext ? onNext : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NovelReaderEndAction extends StatelessWidget {
  const _NovelReaderEndAction({
    required this.palette,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final _JmNovelPalette palette;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: palette.softSurface.withValues(alpha: enabled ? 1 : 0.55),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.panelBorder, width: 0.8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 19,
              color: palette.foreground.withValues(alpha: enabled ? 0.9 : 0.32),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.foreground.withValues(
                    alpha: enabled ? 0.9 : 0.32,
                  ),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NovelReaderLoading extends StatelessWidget {
  const _NovelReaderLoading({required this.palette, required this.wide});

  final _JmNovelPalette palette;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final horizontal = wide
        ? ((media.size.width - 860).clamp(0.0, double.infinity) / 2) + 48
        : 24.0;
    return ListView(
      key: const ValueKey('jm-novel-reader-loading'),
      padding: EdgeInsets.fromLTRB(
        horizontal,
        media.padding.top + 108,
        horizontal,
        media.padding.bottom + 130,
      ),
      children: [
        _bone(palette, width: 58, height: 10),
        const SizedBox(height: 16),
        _bone(palette, width: 220, height: 28),
        const SizedBox(height: 30),
        for (var index = 0; index < 12; index++) ...[
          _bone(
            palette,
            width: index % 4 == 3 ? 190 : double.infinity,
            height: 12,
          ),
          SizedBox(height: index % 4 == 3 ? 24 : 12),
        ],
      ],
    );
  }

  Widget _bone(
    _JmNovelPalette palette, {
    required double width,
    required double height,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: palette.softSurface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class _NovelReaderStateAction {
  const _NovelReaderStateAction({
    required this.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  final Key key;
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;
}

class _NovelReaderStateView extends StatelessWidget {
  const _NovelReaderStateView({
    required this.palette,
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
  });

  final _JmNovelPalette palette;
  final IconData icon;
  final String title;
  final String message;
  final List<_NovelReaderStateAction> actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          MediaQuery.paddingOf(context).top + 92,
          24,
          MediaQuery.paddingOf(context).bottom + 130,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 222).clamp(0, double.infinity),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: palette.softSurface,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: palette.panelBorder),
                    ),
                    child: Icon(icon, color: palette.muted, size: 31),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.foreground,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: actions
                        .map((action) => _buildAction(action))
                        .toList(growable: false),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAction(_NovelReaderStateAction action) {
    final foreground = action.primary ? palette.background : palette.foreground;
    final background = action.primary ? palette.foreground : palette.panel;
    return JmPressable(
      key: action.key,
      onTap: action.onTap,
      haptic: true,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: palette.panelBorder, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(action.icon, size: 18, color: foreground),
            const SizedBox(width: 7),
            Text(
              action.label,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JmNovelCatalogSheet extends StatefulWidget {
  const _JmNovelCatalogSheet({
    required this.novelTitle,
    required this.chapters,
    required this.currentIndex,
    required this.palette,
  });

  final String novelTitle;
  final List<JmNovelChapter> chapters;
  final int currentIndex;
  final _JmNovelPalette palette;

  @override
  State<_JmNovelCatalogSheet> createState() => _JmNovelCatalogSheetState();
}

class _JmNovelCatalogSheetState extends State<_JmNovelCatalogSheet> {
  late final ScrollController _scrollController;
  String? _notice;

  @override
  void initState() {
    super.initState();
    final offset = (widget.currentIndex * 64.0 - 120).clamp(
      0.0,
      double.infinity,
    );
    _scrollController = ScrollController(initialScrollOffset: offset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final max = _scrollController.position.maxScrollExtent;
      if (_scrollController.offset > max) _scrollController.jumpTo(max);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final height = MediaQuery.sizeOf(context).height * 0.84;
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: SizedBox(
          height: height,
          child: Container(
            key: const ValueKey('jm-novel-catalog-sheet'),
            decoration: BoxDecoration(
              color: palette.panel,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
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
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 12, 8),
                  child: Column(
                    children: [
                      Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.muted.withValues(alpha: 0.32),
                          borderRadius: BorderRadius.circular(999),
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
                                  '目录',
                                  style: TextStyle(
                                    color: palette.foreground,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${widget.novelTitle} · 共 ${widget.chapters.length} 章',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.muted,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            key: const ValueKey('jm-novel-catalog-close'),
                            onPressed: () => Navigator.of(context).pop(),
                            tooltip: '关闭目录',
                            icon: Icon(
                              Icons.close_rounded,
                              color: palette.muted,
                              size: 21,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 0.8,
                  thickness: 0.8,
                  color: palette.panelBorder,
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  child: _notice == null
                      ? const SizedBox.shrink()
                      : Container(
                          key: const ValueKey('jm-novel-catalog-notice'),
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: JmColors.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: JmColors.accent.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 17,
                                color: JmColors.accent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _notice!,
                                  style: TextStyle(
                                    color: palette.foreground,
                                    fontSize: 10.5,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 18),
                    itemCount: widget.chapters.length,
                    itemBuilder: (context, index) {
                      final chapter = widget.chapters[index];
                      final current = index == widget.currentIndex;
                      final status = chapter.needLogin
                          ? '需登录'
                          : chapter.needBuy && !chapter.purchased
                          ? '需购买'
                          : chapter.isNew
                          ? 'NEW'
                          : '';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: JmPressable(
                          key: ValueKey('jm-novel-chapter-$index'),
                          onTap: () {
                            if (chapter.locked) {
                              setState(() {
                                _notice = chapter.needLogin
                                    ? '该章节需要登录官方账号'
                                    : '该章节需要在官方渠道购买后阅读';
                              });
                              return;
                            }
                            if (_notice != null) setState(() => _notice = null);
                            Navigator.of(context).pop(index);
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 60),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: current
                                  ? palette.softSurface
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              border: current
                                  ? Border.all(
                                      color: palette.panelBorder,
                                      width: 0.8,
                                    )
                                  : null,
                            ),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 3,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: current
                                        ? JmColors.accent
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        chapter.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: chapter.locked
                                              ? palette.muted
                                              : palette.foreground,
                                          fontSize: 12.5,
                                          fontWeight: current
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                        ),
                                      ),
                                      if (current || status.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          current ? '正在阅读' : status,
                                          style: TextStyle(
                                            color: current
                                                ? JmColors.accent
                                                : status == 'NEW'
                                                ? JmColors.accent
                                                : palette.muted,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                if (chapter.locked)
                                  Icon(
                                    chapter.needLogin
                                        ? Icons.login_rounded
                                        : Icons.lock_outline_rounded,
                                    key: ValueKey(
                                      'jm-novel-chapter-lock-$index',
                                    ),
                                    size: 17,
                                    color: palette.muted,
                                  )
                                else if (current)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: JmColors.accent,
                                  )
                                else
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: palette.muted.withValues(alpha: 0.5),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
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

class _JmNovelSettingsSheet extends StatefulWidget {
  const _JmNovelSettingsSheet({
    required this.initialSettings,
    required this.palette,
    required this.onChanged,
    required this.onCommitted,
  });

  final JmNovelReaderSettings initialSettings;
  final _JmNovelPalette palette;
  final ValueChanged<JmNovelReaderSettings> onChanged;
  final ValueChanged<JmNovelReaderSettings> onCommitted;

  @override
  State<_JmNovelSettingsSheet> createState() => _JmNovelSettingsSheetState();
}

class _JmNovelSettingsSheetState extends State<_JmNovelSettingsSheet> {
  late JmNovelReaderSettings _settings = widget.initialSettings;

  void _change(JmNovelReaderSettings next, {bool commit = false}) {
    setState(() => _settings = next);
    widget.onChanged(next);
    if (commit) widget.onCommitted(next);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final previewPalette = _JmNovelPalette.forTheme(_settings.theme);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 680, maxHeight: maxHeight),
        child: Container(
          key: const ValueKey('jm-novel-reader-settings-sheet'),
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
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '调整会立即预览并自动保存',
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('jm-novel-settings-reset'),
                      onPressed: () {
                        final reset = JmNovelReaderSettings(
                          theme: _settings.theme,
                        );
                        _change(reset, commit: true);
                      },
                      child: const Text('恢复默认'),
                    ),
                    IconButton(
                      key: const ValueKey('jm-novel-settings-close'),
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
                    Expanded(
                      child: _ThemeChoice(
                        key: const ValueKey('jm-novel-theme-light'),
                        palette: palette,
                        selected: _settings.theme == JmNovelReaderTheme.light,
                        label: '浅色',
                        background: const Color(0xFFF7F7F5),
                        foreground: const Color(0xFF252525),
                        onTap: () => _change(
                          _settings.copyWith(theme: JmNovelReaderTheme.light),
                          commit: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ThemeChoice(
                        key: const ValueKey('jm-novel-theme-sepia'),
                        palette: palette,
                        selected: _settings.theme == JmNovelReaderTheme.sepia,
                        label: '护眼',
                        background: const Color(0xFFF2E8D5),
                        foreground: const Color(0xFF3B3025),
                        onTap: () => _change(
                          _settings.copyWith(theme: JmNovelReaderTheme.sepia),
                          commit: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ThemeChoice(
                        key: const ValueKey('jm-novel-theme-dark'),
                        palette: palette,
                        selected: _settings.theme == JmNovelReaderTheme.dark,
                        label: '深色',
                        background: const Color(0xFF111113),
                        foreground: const Color(0xFFE8E4DC),
                        onTap: () => _change(
                          _settings.copyWith(theme: JmNovelReaderTheme.dark),
                          commit: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _SettingsSlider(
                  sliderKey: const ValueKey('jm-novel-font-size-slider'),
                  palette: palette,
                  label: '字号',
                  valueLabel: '${_settings.fontSize.round()} px',
                  value: _settings.fontSize,
                  min: 14,
                  max: 28,
                  divisions: 14,
                  minIcon: const Text('A', style: TextStyle(fontSize: 12)),
                  maxIcon: const Text(
                    'A',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  onChanged: (value) =>
                      _change(_settings.copyWith(fontSize: value)),
                  onChangeEnd: (value) => _change(
                    _settings.copyWith(fontSize: value),
                    commit: true,
                  ),
                ),
                const SizedBox(height: 10),
                _SettingsSlider(
                  sliderKey: const ValueKey('jm-novel-line-height-slider'),
                  palette: palette,
                  label: '行距',
                  valueLabel: _settings.lineHeight.toStringAsFixed(1),
                  value: _settings.lineHeight,
                  min: 1.4,
                  max: 2.4,
                  divisions: 10,
                  onChanged: (value) =>
                      _change(_settings.copyWith(lineHeight: value)),
                  onChangeEnd: (value) => _change(
                    _settings.copyWith(lineHeight: value),
                    commit: true,
                  ),
                ),
                const SizedBox(height: 10),
                _SettingsSlider(
                  sliderKey: const ValueKey(
                    'jm-novel-paragraph-spacing-slider',
                  ),
                  palette: palette,
                  label: '段间距',
                  valueLabel: '${_settings.paragraphSpacing.round()} px',
                  value: _settings.paragraphSpacing,
                  min: 0,
                  max: 40,
                  divisions: 10,
                  onChanged: (value) =>
                      _change(_settings.copyWith(paragraphSpacing: value)),
                  onChangeEnd: (value) => _change(
                    _settings.copyWith(paragraphSpacing: value),
                    commit: true,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: previewPalette.softSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: previewPalette.panelBorder),
                  ),
                  child: Text(
                    '　　${_previewText()}',
                    style: TextStyle(
                      color: previewPalette.foreground.withValues(alpha: 0.9),
                      fontSize: _settings.fontSize,
                      height: _settings.lineHeight,
                      letterSpacing: 0.18,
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

  String _previewText() {
    return '风从窗边经过，书页停在刚才读到的地方。下一次打开时，故事会从这里继续。';
  }
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    super.key,
    required this.palette,
    required this.selected,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final _JmNovelPalette palette;
  final bool selected;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      haptic: true,
      borderRadius: BorderRadius.circular(17),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: background,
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
                  width: 3,
                  height: 12,
                  decoration: BoxDecoration(
                    color: foreground.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 3),
                Container(
                  width: 3,
                  height: 12,
                  decoration: BoxDecoration(
                    color: foreground.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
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

class _SettingsSlider extends StatelessWidget {
  const _SettingsSlider({
    required this.sliderKey,
    required this.palette,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    required this.onChangeEnd,
    this.minIcon,
    this.maxIcon,
  });

  final Key sliderKey;
  final _JmNovelPalette palette;
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final Widget? minIcon;
  final Widget? maxIcon;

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
        Row(
          children: [
            if (minIcon != null) ...[
              DefaultTextStyle(
                style: TextStyle(color: palette.muted),
                child: minIcon!,
              ),
              const SizedBox(width: 3),
            ],
            Expanded(
              child: SliderTheme(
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
            ),
            if (maxIcon != null) ...[
              const SizedBox(width: 3),
              DefaultTextStyle(
                style: TextStyle(color: palette.muted),
                child: maxIcon!,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

List<String> _novelParagraphs(String text) {
  final normalized = text
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .trim();
  if (normalized.isEmpty) return const [];
  final paragraphs = <String>[];
  for (final raw in normalized.split(RegExp(r'\n+'))) {
    final paragraph = raw.trim();
    if (paragraph.isEmpty) continue;
    if (paragraph.length <= 640) {
      paragraphs.add(paragraph);
      continue;
    }
    var start = 0;
    while (start < paragraph.length) {
      var end = (start + 640).clamp(0, paragraph.length);
      if (end < paragraph.length) {
        var split = -1;
        for (var index = end - 1; index > start + 280; index--) {
          if ('。！？!?；;'.contains(paragraph[index])) {
            split = index + 1;
            break;
          }
        }
        if (split > start) end = split;
      }
      final chunk = paragraph.substring(start, end).trim();
      if (chunk.isNotEmpty) paragraphs.add(chunk);
      start = end;
      while (start < paragraph.length && paragraph[start].trim().isEmpty) {
        start++;
      }
    }
  }
  return paragraphs;
}
