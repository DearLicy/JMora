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
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          return SafeArea(
            top: false,
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '阅读设置',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    '阅读方式',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.view_agenda_rounded),
                        label: Text('纵向'),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.looks_two_rounded),
                        label: Text('翻页'),
                      ),
                    ],
                    selected: {_horizontal},
                    onSelectionChanged: (value) {
                      final horizontal = value.first;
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
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('适应宽度')),
                      ButtonSegment(value: false, label: Text('适应高度')),
                    ],
                    selected: {_fitWidth},
                    onSelectionChanged: (value) {
                      setState(() => _fitWidth = value.first);
                      unawaited(preferences.setReaderFitWidth(value.first));
                      setSheetState(() {});
                    },
                  ),
                  const SizedBox(height: 18),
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
                      unawaited(preferences.setPreloadLimit(value.round()));
                      setSheetState(() {});
                    },
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('完成'),
                    ),
                  ),
                ],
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
    return Scaffold(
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
          _TopReaderBar(
            visible: _controlsVisible,
            title: widget.title,
            chapter: read?.name ?? '',
            page: _page,
            total: read?.images.length ?? 0,
            onBack: () => Navigator.maybePop(context),
            onSettings: _showSettings,
            onChapters: widget.chapters.isEmpty ? null : _showChapters,
          ),
          _BottomReaderBar(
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
            onProgressStart: () => setState(() => _controlsVisible = true),
            onProgressChanged: (value) {
              final count = read?.images.length ?? 0;
              if (count <= 1) return;
              _goToPage((value * (count - 1)).round() + 1);
            },
            onToggleMode: () {
              setState(() => _horizontal = !_horizontal);
              if (_horizontal) _pages.jumpToPage(_page - 1);
              _scheduleHide();
            },
            onToggleFit: () => setState(() => _fitWidth = !_fitWidth),
            onSettings: _showSettings,
          ),
        ],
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
    await context.read<JmAppController>().saveReadingPosition(
      albumId: widget.albumId,
      readId: widget.readId,
      chapterTitle: widget.title,
      albumTitle: widget.albumTitle,
      coverUrl: widget.coverUrl,
      page: page,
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

class _TopReaderBar extends StatelessWidget {
  const _TopReaderBar({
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
    return Align(
      alignment: Alignment.topCenter,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 22,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            chapter.isEmpty
                                ? '$page / $total'
                                : '$chapter  ·  $page / $total',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onChapters != null)
                      IconButton(
                        onPressed: onChapters,
                        icon: const Icon(
                          Icons.menu_book_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    IconButton(
                      onPressed: onSettings,
                      icon: const Icon(
                        Icons.tune_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomReaderBar extends StatelessWidget {
  const _BottomReaderBar({
    required this.visible,
    required this.page,
    required this.total,
    required this.progress,
    required this.horizontal,
    required this.fitWidth,
    required this.onProgressStart,
    required this.onProgressChanged,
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
  final VoidCallback onToggleMode;
  final VoidCallback onToggleFit;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.68),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black45,
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${page.clamp(1, total == 0 ? 1 : total)} / $total',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 2.5,
                              activeTrackColor: JmColors.accent,
                              inactiveTrackColor: Colors.white24,
                              thumbColor: Colors.white,
                              overlayColor: JmColors.accent.withValues(
                                alpha: 0.18,
                              ),
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 4,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 13,
                              ),
                            ),
                            child: Slider(
                              value: progress.clamp(0.0, 1.0),
                              onChangeStart: (_) => onProgressStart(),
                              onChanged: onProgressChanged,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _ReaderTool(
                          icon: horizontal
                              ? Icons.view_agenda_rounded
                              : Icons.looks_two_rounded,
                          label: horizontal ? '纵向' : '翻页',
                          onTap: onToggleMode,
                        ),
                        const SizedBox(width: 7),
                        _ReaderTool(
                          icon: fitWidth
                              ? Icons.fit_screen_rounded
                              : Icons.fit_screen_outlined,
                          label: fitWidth ? '宽' : '高',
                          onTap: onToggleFit,
                        ),
                        const SizedBox(width: 7),
                        _ReaderTool(
                          icon: Icons.tune_rounded,
                          label: '设置',
                          onTap: onSettings,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReaderTool extends StatelessWidget {
  const _ReaderTool({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      semanticLabel: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.065),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white70, size: 18),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 9),
            ),
          ],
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.image_not_supported_outlined,
              color: Colors.white38,
              size: 46,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onRetry, child: const Text('重试')),
            ],
          ],
        ),
      ),
    );
  }
}
