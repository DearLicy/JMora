import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api/jm_api.dart';
import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_scrambled_image.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';

final ThemeData _readerTheme = buildJmTheme(Brightness.dark);

class JmReaderPage extends StatefulWidget {
  const JmReaderPage({
    super.key,
    required this.readId,
    required this.albumId,
    required this.title,
    this.albumTitle = '',
    this.coverUrl = '',
    this.chapters = const [],
    this.initialPage = 1,
  });

  final String readId;
  final String albumId;
  final String title;
  final String albumTitle;
  final String coverUrl;
  final List<JmChapter> chapters;
  final int initialPage;

  @override
  State<JmReaderPage> createState() => _JmReaderPageState();
}

class _JmReaderPageState extends State<JmReaderPage> {
  JmReadData? _read;
  String? _error;
  bool _loading = true;
  late bool _horizontal;
  late bool _fitWidth;
  late bool _tapToTurn;
  late int _preloadLimit;
  bool _controlsVisible = true;
  bool _initialScrollApplied = false;
  late int _page = widget.initialPage < 1 ? 1 : widget.initialPage;
  double _verticalFraction = 0;
  Timer? _hideTimer;
  final _scroll = ScrollController();
  late final _pages = PageController(initialPage: _page - 1);

  @override
  void initState() {
    super.initState();
    final preferences = context.read<JmPreferencesController>();
    _horizontal = preferences.readerMode == 'paged';
    _fitWidth = preferences.readerFitWidth;
    _tapToTurn = preferences.readerTapToTurn;
    _preloadLimit = preferences.preloadLimit;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _load();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _scroll.dispose();
    _pages.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final read = await context.read<JmAppController>().api.getRead(
        widget.readId,
      );
      if (read.images.isEmpty) {
        throw const JmApiException('这条线路返回了空画页，请切换线路后重试');
      }
      if (!mounted) return;
      setState(() {
        _read = read;
        if (_page > read.images.length) _page = read.images.length;
        if (_page < 1) _page = 1;
        _loading = false;
      });
      unawaited(_rememberPage(_page));
      unawaited(_recordHistory());
      unawaited(_warmAround(_page));
      _scheduleHide();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _horizontal || _initialScrollApplied) return;
        final count = read.images.length;
        if (count <= 1 || !_scroll.hasClients) return;
        _initialScrollApplied = true;
        final fraction = (_page - 1) / (count - 1);
        _scroll.jumpTo(_scroll.position.maxScrollExtent * fraction);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && !_loading) setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  void _goToPage(int page) {
    final count = _read?.images.length ?? 0;
    if (count == 0) return;
    final next = page.clamp(1, count);
    if (next == _page) return;
    setState(() => _page = next);
    if (_horizontal) {
      _pages.jumpToPage(next - 1);
    } else if (_scroll.hasClients) {
      final fraction = count == 1 ? 0.0 : (next - 1) / (count - 1);
      _scroll.animateTo(
        _scroll.position.maxScrollExtent * fraction,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
    unawaited(_rememberPage(next));
    unawaited(_warmAround(next));
    _scheduleHide();
  }

  void _handleSurfaceTap(TapUpDetails details) {
    final width = MediaQuery.sizeOf(context).width;
    if (_horizontal && _tapToTurn) {
      if (details.localPosition.dx < width * 0.24) {
        _goToPage(_page - 1);
        return;
      }
      if (details.localPosition.dx > width * 0.76) {
        _goToPage(_page + 1);
        return;
      }
    }
    _toggleControls();
  }

  void _updateVerticalProgress(ScrollMetrics metrics) {
    final fraction = metrics.maxScrollExtent <= 0
        ? 0.0
        : (metrics.pixels / metrics.maxScrollExtent).clamp(0.0, 1.0);
    final count = _read?.images.length ?? 0;
    final page = count <= 1 ? 1 : 1 + (fraction * (count - 1)).round();
    final changed = page != _page;
    setState(() {
      _verticalFraction = fraction;
      _page = page;
    });
    if (changed) {
      unawaited(_rememberPage(page));
      unawaited(_warmAround(page));
    }
  }

  Future<void> _showSettings() async {
    final preferences = context.read<JmPreferencesController>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final maxHeight = MediaQuery.sizeOf(context).height * 0.86;
          return Theme(
            data: _readerTheme,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                constraints: BoxConstraints(maxHeight: maxHeight),
                decoration: BoxDecoration(
                  color: _readerTheme.colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                '阅读设置',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          '阅读方式',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        JmSegmentedControl<bool>(
                          segments: const [
                            JmSegment(
                              value: false,
                              icon: Icons.view_agenda_rounded,
                              label: '纵向',
                            ),
                            JmSegment(
                              value: true,
                              icon: Icons.looks_two_rounded,
                              label: '翻页',
                            ),
                          ],
                          selected: _horizontal,
                          onChanged: (horizontal) {
                            setState(() => _horizontal = horizontal);
                            unawaited(
                              preferences.setReaderMode(
                                horizontal ? 'paged' : 'vertical',
                              ),
                            );
                            setSheetState(() {});
                            if (horizontal) {
                              _pages.jumpToPage(_page - 1);
                            }
                          },
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          '画页适配',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        JmSegmentedControl<bool>(
                          segments: const [
                            JmSegment(value: true, label: '适应宽度'),
                            JmSegment(value: false, label: '适应高度'),
                          ],
                          selected: _fitWidth,
                          onChanged: (fitWidth) {
                            setState(() => _fitWidth = fitWidth);
                            unawaited(preferences.setReaderFitWidth(fitWidth));
                            setSheetState(() {});
                          },
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('点击边缘翻页'),
                          subtitle: const Text('横向阅读时点击左右区域切换画页'),
                          value: _tapToTurn,
                          activeTrackColor: JmColors.accent,
                          onChanged: (value) {
                            setState(() => _tapToTurn = value);
                            unawaited(preferences.setReaderTapToTurn(value));
                            setSheetState(() {});
                          },
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                '预加载画页',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '$_preloadLimit 张',
                              style: const TextStyle(
                                color: JmColors.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _preloadLimit.toDouble(),
                          min: 4,
                          max: 40,
                          divisions: 9,
                          activeColor: JmColors.accent,
                          onChanged: (value) {
                            setState(() => _preloadLimit = value.round());
                            unawaited(
                              preferences.setPreloadLimit(value.round()),
                            );
                            setSheetState(() {});
                          },
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            child: const Text('完成'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    final read = _read;
    return Theme(
      data: _readerTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: _handleSurfaceTap,
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: JmColors.accent),
                    )
                  : _error != null
                  ? _ReaderError(message: _error!, onRetry: _load)
                  : read == null
                  ? const _ReaderError(message: '没有可阅读的画页')
                  : _buildContent(read),
            ),
            JmReaderTopBar(
              visible: _controlsVisible,
              title: widget.title,
              chapter: read?.name ?? '',
              page: _page,
              total: read?.images.length ?? 0,
              onBack: () => Navigator.maybePop(context),
              onSettings: _showSettings,
              onChapters: widget.chapters.isEmpty ? null : _showChapters,
            ),
            JmReaderBottomBar(
              visible: _controlsVisible,
              page: _page,
              total: read?.images.length ?? 0,
              progress: _horizontal
                  ? (read == null || read.images.length <= 1
                        ? 0
                        : (_page - 1) / (read.images.length - 1))
                  : _verticalFraction,
              horizontal: _horizontal,
              fitWidth: _fitWidth,
              onProgressStart: () {
                _hideTimer?.cancel();
                setState(() => _controlsVisible = true);
              },
              onProgressChanged: (value) {
                final count = read?.images.length ?? 0;
                if (count <= 1) return;
                _goToPage((value * (count - 1)).round() + 1);
              },
              onProgressEnd: _scheduleHide,
              onToggleMode: () {
                setState(() => _horizontal = !_horizontal);
                if (_horizontal) _pages.jumpToPage(_page - 1);
                _scheduleHide();
              },
              onToggleFit: () {
                setState(() => _fitWidth = !_fitWidth);
                _scheduleHide();
              },
              onSettings: _showSettings,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(JmReadData read) {
    if (_horizontal) {
      return PageView.builder(
        controller: _pages,
        itemCount: read.images.length,
        onPageChanged: (index) {
          setState(() => _page = index + 1);
          unawaited(_rememberPage(_page));
          unawaited(_warmAround(_page));
          _scheduleHide();
        },
        itemBuilder: (context, index) {
          return InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: SizedBox.expand(
              child: JmScrambledImage(
                url: read.images[index].url,
                aid: read.id,
                scrambleId: read.scrambleId,
                fit: _fitWidth ? BoxFit.fitWidth : BoxFit.contain,
              ),
            ),
          );
        },
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.axis == Axis.vertical) {
          _updateVerticalProgress(notification.metrics);
        }
        return false;
      },
      child: ListView.builder(
        controller: _scroll,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: read.images.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: _fitWidth ? 0 : 10,
              vertical: 1,
            ),
            child: JmScrambledImage(
              url: read.images[index].url,
              aid: read.id,
              scrambleId: read.scrambleId,
              fit: _fitWidth ? BoxFit.fitWidth : BoxFit.contain,
            ),
          );
        },
      ),
    );
  }

  Future<void> _recordHistory() async {
    try {
      await context.read<JmAppController>().api.recordHistory(widget.albumId);
    } catch (_) {}
  }

  Future<void> _warmAround(int page) async {
    final read = _read;
    if (read == null || read.images.isEmpty || !mounted) return;
    final radius = (_preloadLimit / 2).ceil();
    final start = (page - radius).clamp(1, read.images.length);
    final end = (page + radius).clamp(1, read.images.length);
    await preloadJmImages(
      context,
      read.images.sublist(start - 1, end).map((image) => image.url),
      limit: _preloadLimit,
    );
  }

  Future<void> _rememberPage(int page) async {
    final total = _read?.images.length ?? 0;
    await context.read<JmAppController>().saveReadingPosition(
      albumId: widget.albumId,
      readId: widget.readId,
      chapterTitle: widget.title,
      albumTitle: widget.albumTitle,
      coverUrl: widget.coverUrl,
      page: page,
      progress: total <= 0 ? 0 : page / total,
    );
  }

  Future<void> _showChapters() async {
    final selected = await showModalBottomSheet<JmChapter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: Text(
                '选择章节',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                itemCount: widget.chapters.length,
                itemBuilder: (context, index) {
                  final chapter = widget.chapters[index];
                  final active = chapter.id == widget.readId;
                  return ListTile(
                    onTap: () => Navigator.pop(context, chapter),
                    leading: CircleAvatar(
                      radius: 15,
                      backgroundColor: active
                          ? JmColors.accent
                          : JmColors.accent.withValues(alpha: 0.1),
                      child: Text(
                        active ? '读' : '${chapter.sort}',
                        style: TextStyle(
                          color: active ? Colors.white : JmColors.accent,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    title: Text(
                      chapter.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: active
                        ? const Icon(
                            Icons.play_circle_fill_rounded,
                            color: JmColors.accent,
                          )
                        : const Icon(Icons.chevron_right_rounded),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (selected == null || selected.id == widget.readId || !mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => JmReaderPage(
          readId: selected.id,
          albumId: widget.albumId,
          title: selected.name,
          albumTitle: widget.albumTitle,
          coverUrl: widget.coverUrl,
          chapters: widget.chapters,
          initialPage: 1,
        ),
      ),
    );
  }
}

class JmReaderTopBar extends StatelessWidget {
  const JmReaderTopBar({
    super.key,
    required this.visible,
    required this.title,
    required this.chapter,
    required this.page,
    required this.total,
    required this.onBack,
    required this.onSettings,
    this.onChapters,
  });

  final bool visible;
  final String title;
  final String chapter;
  final int page;
  final int total;
  final VoidCallback onBack;
  final VoidCallback onSettings;
  final VoidCallback? onChapters;

  @override
  Widget build(BuildContext context) {
    final pageLabel = total <= 0
        ? '-- / --'
        : '${page.clamp(1, total)} / $total';
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !visible,
            child: ExcludeSemantics(
              excluding: !visible,
              child: AnimatedSlide(
                offset: visible ? Offset.zero : const Offset(0, -0.12),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: visible ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Container(
                    key: const ValueKey('jm-reader-top-panel'),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.9),
                          Colors.black.withValues(alpha: 0.58),
                          Colors.transparent,
                        ],
                        stops: const [0, 0.68, 1],
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Center(
                        heightFactor: 1,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 920),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
                            child: Row(
                              children: [
                                IconButton(
                                  key: const ValueKey('jm-reader-back'),
                                  onPressed: onBack,
                                  tooltip: '返回',
                                  icon: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          shadows: [
                                            Shadow(
                                              color: Color(0x7A000000),
                                              blurRadius: 12,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        chapter.isEmpty ? pageLabel : chapter,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (onChapters != null)
                                  IconButton(
                                    key: const ValueKey('jm-reader-chapters'),
                                    onPressed: onChapters,
                                    tooltip: '选择章节',
                                    icon: const Icon(
                                      Icons.menu_book_rounded,
                                      color: Colors.white,
                                      size: 19,
                                    ),
                                  ),
                                IconButton(
                                  key: const ValueKey('jm-reader-settings'),
                                  onPressed: onSettings,
                                  tooltip: '阅读设置',
                                  icon: const Icon(
                                    Icons.tune_rounded,
                                    color: Colors.white,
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
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class JmReaderBottomBar extends StatelessWidget {
  const JmReaderBottomBar({
    super.key,
    required this.visible,
    required this.page,
    required this.total,
    required this.progress,
    required this.horizontal,
    required this.fitWidth,
    required this.onProgressStart,
    required this.onProgressChanged,
    required this.onProgressEnd,
    required this.onToggleMode,
    required this.onToggleFit,
    required this.onSettings,
  });

  final bool visible;
  final int page;
  final int total;
  final double progress;
  final bool horizontal;
  final bool fitWidth;
  final VoidCallback onProgressStart;
  final ValueChanged<double> onProgressChanged;
  final VoidCallback onProgressEnd;
  final VoidCallback onToggleMode;
  final VoidCallback onToggleFit;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final pageLabel = total <= 0
        ? '-- / --'
        : '${page.clamp(1, total)} / $total';
    final clampedProgress = total <= 1
        ? 0.0
        : progress.clamp(0.0, 1.0).toDouble();
    final percent = total == 1 ? 100 : (clampedProgress * 100).round();
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        final dense = constraints.maxHeight < 600;
        final progressControl = _ReaderProgress(
          page: page,
          total: total,
          pageLabel: pageLabel,
          percent: percent,
          progress: clampedProgress,
          dense: dense || wide,
          onProgressStart: onProgressStart,
          onProgressChanged: onProgressChanged,
          onProgressEnd: onProgressEnd,
        );
        final tools = [
          _ReaderTool(
            key: const ValueKey('jm-reader-mode'),
            icon: horizontal
                ? Icons.view_agenda_rounded
                : Icons.looks_two_rounded,
            label: horizontal ? '切换纵向' : '切换翻页',
            onTap: onToggleMode,
            compact: wide,
          ),
          _ReaderTool(
            key: const ValueKey('jm-reader-fit'),
            icon: fitWidth
                ? Icons.fit_screen_rounded
                : Icons.fit_screen_outlined,
            label: fitWidth ? '适应宽度' : '适应高度',
            onTap: onToggleFit,
            compact: wide,
          ),
          _ReaderTool(
            key: const ValueKey('jm-reader-tool-settings'),
            icon: Icons.tune_rounded,
            label: '阅读设置',
            onTap: onSettings,
            compact: wide,
          ),
        ];
        final panel = Container(
          key: const ValueKey('jm-reader-bottom-panel'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xF5101013),
            borderRadius: wide
                ? BorderRadius.circular(26)
                : BorderRadius.vertical(top: Radius.circular(dense ? 20 : 24)),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.09),
              width: 0.7,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.34),
                blurRadius: 28,
                offset: const Offset(0, -10),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            minimum: EdgeInsets.only(bottom: wide ? 0 : 4),
            child: wide
                ? Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      dense ? 10 : 13,
                      16,
                      dense ? 8 : 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(child: progressControl),
                        const SizedBox(width: 18),
                        Container(
                          width: 1,
                          height: 36,
                          color: Colors.white.withValues(alpha: 0.09),
                        ),
                        const SizedBox(width: 8),
                        for (var index = 0; index < tools.length; index++) ...[
                          if (index > 0) const SizedBox(width: 2),
                          tools[index],
                        ],
                      ],
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.fromLTRB(16, dense ? 8 : 10, 16, 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        progressControl,
                        Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: dense ? 4 : 6,
                          ),
                          child: Divider(
                            height: 1,
                            thickness: 0.7,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            for (var index = 0; index < tools.length; index++)
                              Expanded(child: tools[index]),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        );
        return Align(
          alignment: Alignment.bottomCenter,
          child: IgnorePointer(
            ignoring: !visible,
            child: ExcludeSemantics(
              excluding: !visible,
              child: AnimatedSlide(
                offset: visible ? Offset.zero : const Offset(0, 0.16),
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: visible ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Padding(
                    padding: wide
                        ? const EdgeInsets.fromLTRB(24, 0, 24, 20)
                        : EdgeInsets.zero,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: wide ? 780 : double.infinity,
                      ),
                      child: panel,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReaderProgress extends StatelessWidget {
  const _ReaderProgress({
    required this.page,
    required this.total,
    required this.pageLabel,
    required this.percent,
    required this.progress,
    required this.dense,
    required this.onProgressStart,
    required this.onProgressChanged,
    required this.onProgressEnd,
  });

  final int page;
  final int total;
  final String pageLabel;
  final int percent;
  final double progress;
  final bool dense;
  final VoidCallback onProgressStart;
  final ValueChanged<double> onProgressChanged;
  final VoidCallback onProgressEnd;

  @override
  Widget build(BuildContext context) {
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 2.5,
        activeTrackColor: Colors.white.withValues(alpha: 0.92),
        inactiveTrackColor: Colors.white.withValues(alpha: 0.16),
        disabledActiveTrackColor: Colors.white.withValues(alpha: 0.42),
        disabledInactiveTrackColor: Colors.white.withValues(alpha: 0.12),
        thumbColor: Colors.white,
        disabledThumbColor: Colors.white54,
        overlayColor: Colors.white.withValues(alpha: 0.12),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 5.5,
          disabledThumbRadius: 4.5,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
      ),
      child: Slider(
        key: const ValueKey('jm-reader-progress'),
        value: progress,
        onChangeStart: total <= 1 ? null : (_) => onProgressStart(),
        onChanged: total <= 1 ? null : onProgressChanged,
        onChangeEnd: total <= 1 ? null : (_) => onProgressEnd(),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Semantics(
              label: total <= 0 ? '阅读进度未知' : '第 $page 页，共 $total 页',
              child: ExcludeSemantics(
                child: RichText(
                  key: const ValueKey('jm-reader-page-summary'),
                  text: TextSpan(
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                    children: [
                      TextSpan(
                        text: total <= 0
                            ? pageLabel.split(' / ').first
                            : '${page.clamp(1, total)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          height: 1,
                          letterSpacing: -0.3,
                        ),
                      ),
                      TextSpan(
                        text: total <= 0 ? '  /  --' : '  /  $total',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.52),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Spacer(),
            ExcludeSemantics(
              child: Text(
                '$percent%',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.48),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: dense ? 34 : 40, child: slider),
      ],
    );
  }
}

class _ReaderTool extends StatelessWidget {
  const _ReaderTool({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    required this.compact,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      haptic: true,
      borderRadius: BorderRadius.circular(18),
      pressedOpacity: 0.56,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: compact ? 44 : 52),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 6,
            vertical: compact ? 7 : 5,
          ),
          child: compact
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: Colors.white.withValues(alpha: 0.9),
                      size: 20,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: Colors.white.withValues(alpha: 0.9),
                      size: 22,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ReaderError extends StatelessWidget {
  const _ReaderError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return JmEmptyState(
      icon: Icons.image_not_supported_outlined,
      title: '画页加载失败',
      message: message,
      action: onRetry == null
          ? null
          : OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('重新加载'),
            ),
    );
  }
}
