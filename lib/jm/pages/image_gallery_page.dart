import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_pressable.dart';

typedef JmGalleryImageBuilder =
    Widget Function(BuildContext context, String url, BoxFit fit);

class JmImageGalleryPage extends StatefulWidget {
  const JmImageGalleryPage({
    super.key,
    required this.images,
    this.initialIndex = 0,
    this.title = '作品浏览',
    this.preloadImages = true,
    this.imageBuilder,
  });

  final List<String> images;
  final int initialIndex;
  final String title;
  final bool preloadImages;
  final JmGalleryImageBuilder? imageBuilder;

  @override
  State<JmImageGalleryPage> createState() => _JmImageGalleryPageState();
}

class _JmImageGalleryPageState extends State<JmImageGalleryPage> {
  late final PageController _pages = PageController(initialPage: _initialIndex);
  late final List<GlobalKey<_GalleryImageViewState>> _imageKeys = List.generate(
    widget.images.length,
    (_) => GlobalKey<_GalleryImageViewState>(),
  );
  late int _index = _initialIndex;
  Timer? _hideTimer;
  bool _controlsVisible = true;
  bool _fitCover = false;
  double _zoomScale = 1;

  int get _initialIndex => widget.images.isEmpty
      ? 0
      : widget.initialIndex.clamp(0, widget.images.length - 1);

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _preloadAround(_index);
    });
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _pages.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _controlsVisible = false);
    });
  }

  void _showControls() {
    setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  void _onPageChanged(int index) {
    for (var i = 0; i < _imageKeys.length; i++) {
      if (i != index) {
        _imageKeys[i].currentState?.resetZoom(notify: false);
      }
    }
    setState(() {
      _index = index;
      _zoomScale = 1;
      _controlsVisible = true;
    });
    _scheduleHide();
    _preloadAround(index);
  }

  void _preloadAround(int index) {
    if (!widget.preloadImages || widget.images.isEmpty) return;
    final start = (index - 1).clamp(0, widget.images.length - 1);
    final end = (index + 1).clamp(0, widget.images.length - 1);
    unawaited(
      preloadJmImages(context, widget.images.sublist(start, end + 1), limit: 3),
    );
  }

  void _goTo(int target) {
    if (target < 0 || target >= widget.images.length || target == _index) {
      return;
    }
    _showControls();
    unawaited(
      _pages.animateToPage(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _toggleFit() {
    setState(() {
      _fitCover = !_fitCover;
      _zoomScale = 1;
    });
    _showControls();
  }

  void _onZoomChanged(double scale) {
    final next = scale.clamp(1.0, 4.0);
    if ((next - _zoomScale).abs() < 0.01) return;
    setState(() {
      _zoomScale = next;
      _controlsVisible = true;
    });
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              _GalleryTopBar(
                title: widget.title,
                fitCover: _fitCover,
                onBack: () => Navigator.maybePop(context),
                onToggleFit: _toggleFit,
              ),
              const Expanded(
                child: Center(
                  child: Text(
                    '没有可浏览的图片',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 760;
          final fit = _fitCover ? BoxFit.cover : BoxFit.contain;
          return Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                key: const ValueKey('jm-gallery-pages'),
                controller: _pages,
                itemCount: widget.images.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  final url = widget.images[index];
                  return _GalleryImageView(
                    key: _imageKeys[index],
                    index: index,
                    url: url,
                    fit: fit,
                    imageBuilder: widget.imageBuilder,
                    onTap: _toggleControls,
                    onZoomChanged: _onZoomChanged,
                  );
                },
              ),
              if (wide && widget.images.length > 1)
                Positioned(
                  left: 18,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _GalleryFloatingButton(
                      key: const ValueKey('jm-gallery-prev'),
                      icon: Icons.chevron_left_rounded,
                      label: '上一张',
                      onTap: _index == 0 ? null : () => _goTo(_index - 1),
                      visible: _controlsVisible,
                    ),
                  ),
                ),
              if (wide && widget.images.length > 1)
                Positioned(
                  right: 18,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _GalleryFloatingButton(
                      key: const ValueKey('jm-gallery-next'),
                      icon: Icons.chevron_right_rounded,
                      label: '下一张',
                      onTap: _index == widget.images.length - 1
                          ? null
                          : () => _goTo(_index + 1),
                      visible: _controlsVisible,
                    ),
                  ),
                ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: ExcludeSemantics(
                    excluding: !_controlsVisible,
                    child: AnimatedSlide(
                      offset: _controlsVisible
                          ? Offset.zero
                          : const Offset(0, -0.12),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        key: const ValueKey('jm-gallery-controls-top'),
                        opacity: _controlsVisible ? 1 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: _GalleryTopBar(
                          title: widget.title,
                          fitCover: _fitCover,
                          onBack: () => Navigator.maybePop(context),
                          onToggleFit: _toggleFit,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 0,
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: ExcludeSemantics(
                    excluding: !_controlsVisible,
                    child: AnimatedSlide(
                      offset: _controlsVisible
                          ? Offset.zero
                          : const Offset(0, 0.28),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        key: const ValueKey('jm-gallery-controls-bottom'),
                        opacity: _controlsVisible ? 1 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: SafeArea(
                          top: false,
                          minimum: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _GalleryPill(
                                key: const ValueKey('jm-gallery-index'),
                                child: Text(
                                  '${_index + 1} / ${widget.images.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              if (_zoomScale > 1.01) ...[
                                const SizedBox(width: 8),
                                _GalleryPill(
                                  key: const ValueKey('jm-gallery-zoom'),
                                  child: Text(
                                    '${_zoomScale.toStringAsFixed(1)}x',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GalleryImageView extends StatefulWidget {
  const _GalleryImageView({
    super.key,
    required this.index,
    required this.url,
    required this.fit,
    required this.imageBuilder,
    required this.onTap,
    required this.onZoomChanged,
  });

  final int index;
  final String url;
  final BoxFit fit;
  final JmGalleryImageBuilder? imageBuilder;
  final VoidCallback onTap;
  final ValueChanged<double> onZoomChanged;

  @override
  State<_GalleryImageView> createState() => _GalleryImageViewState();
}

class _GalleryImageViewState extends State<_GalleryImageView>
    with SingleTickerProviderStateMixin {
  final TransformationController _transform = TransformationController();
  late final AnimationController _zoomController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  Animation<Matrix4>? _zoomAnimation;
  Offset _doubleTapPosition = Offset.zero;
  int _retryToken = 0;

  @override
  void initState() {
    super.initState();
    _zoomController.addListener(_onZoomTick);
  }

  @override
  void didUpdateWidget(covariant _GalleryImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fit != widget.fit) {
      resetZoom(notify: false);
    }
  }

  @override
  void dispose() {
    _zoomController
      ..removeListener(_onZoomTick)
      ..dispose();
    _transform.dispose();
    super.dispose();
  }

  void _onZoomTick() {
    final animation = _zoomAnimation;
    if (animation != null) _transform.value = animation.value;
  }

  void _handleInteractionStart(ScaleStartDetails details) {
    _zoomController.stop();
  }

  void _notifyZoom() {
    widget.onZoomChanged(_transform.value.getMaxScaleOnAxis());
  }

  void _toggleZoom() {
    final current = _transform.value.getMaxScaleOnAxis();
    if (current > 1.01) {
      _animateZoom(Matrix4.identity(), 1);
      return;
    }
    const scale = 2.5;
    final position = _doubleTapPosition;
    final target = Matrix4.identity()
      ..translateByDouble(
        -position.dx * (scale - 1),
        -position.dy * (scale - 1),
        0,
        1,
      )
      ..scaleByDouble(scale, scale, 1, 1);
    _animateZoom(target, scale);
  }

  void _animateZoom(Matrix4 target, double scale) {
    _zoomController.stop();
    _zoomAnimation = Matrix4Tween(begin: _transform.value, end: target).animate(
      CurvedAnimation(parent: _zoomController, curve: Curves.easeOutCubic),
    );
    _zoomController.forward(from: 0);
    widget.onZoomChanged(scale);
  }

  void resetZoom({bool notify = true}) {
    _zoomController.stop();
    _transform.value = Matrix4.identity();
    if (notify) widget.onZoomChanged(1);
  }

  void _retry() {
    resetZoom();
    setState(() => _retryToken++);
  }

  @override
  Widget build(BuildContext context) {
    final image =
        widget.imageBuilder?.call(context, widget.url, widget.fit) ??
        JmBrowserImage(
          key: ValueKey('${widget.url}-$_retryToken'),
          url: widget.url,
          fit: widget.fit,
          placeholder: const _GalleryImagePlaceholder(),
          loadingPlaceholder: const _GalleryImagePlaceholder(loading: true),
          errorPlaceholder: _GalleryImagePlaceholder(onRetry: _retry),
        );
    return GestureDetector(
      key: ValueKey('jm-gallery-surface-${widget.index}'),
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onDoubleTapDown: (details) {
        _doubleTapPosition = details.localPosition;
      },
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 4,
        panEnabled: true,
        scaleEnabled: true,
        onInteractionStart: _handleInteractionStart,
        onInteractionUpdate: (_) => _notifyZoom(),
        onInteractionEnd: (_) => _notifyZoom(),
        child: SizedBox.expand(child: image),
      ),
    );
  }
}

class _GalleryTopBar extends StatelessWidget {
  const _GalleryTopBar({
    required this.title,
    required this.fitCover,
    required this.onBack,
    required this.onToggleFit,
  });

  final String title;
  final bool fitCover;
  final VoidCallback onBack;
  final VoidCallback onToggleFit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black87, Colors.black38, Colors.transparent],
          stops: [0, 0.7, 1],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 16),
              child: Row(
                children: [
                  _GalleryFloatingButton(
                    key: const ValueKey('jm-gallery-back'),
                    icon: Icons.arrow_back_ios_new_rounded,
                    label: '返回',
                    onTap: onBack,
                    visible: true,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(color: Color(0x7A000000), blurRadius: 10),
                        ],
                      ),
                    ),
                  ),
                  _GalleryFloatingButton(
                    key: const ValueKey('jm-gallery-fit'),
                    icon: fitCover
                        ? Icons.crop_free_rounded
                        : Icons.fit_screen_outlined,
                    label: fitCover ? '适应屏幕' : '填充屏幕',
                    onTap: onToggleFit,
                    visible: true,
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

class _GalleryFloatingButton extends StatelessWidget {
  const _GalleryFloatingButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    required this.visible,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return IgnorePointer(
      ignoring: !enabled || !visible,
      child: AnimatedOpacity(
        opacity: !visible
            ? 0
            : enabled
            ? 1
            : 0.32,
        duration: const Duration(milliseconds: 160),
        child: JmPressable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          pressedOpacity: 0.58,
          semanticLabel: label,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.52),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _GalleryPill extends StatelessWidget {
  const _GalleryPill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: child,
    );
  }
}

class _GalleryImagePlaceholder extends StatelessWidget {
  const _GalleryImagePlaceholder({this.loading = false, this.onRetry});

  final bool loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: JmColors.accent,
                ),
              )
            : onRetry == null
            ? const Text(
                '图片加载失败',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              )
            : JmPressable(
                onTap: onRetry,
                borderRadius: BorderRadius.circular(14),
                semanticLabel: '重新加载图片',
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.refresh_rounded,
                        color: Colors.white70,
                        size: 18,
                      ),
                      SizedBox(width: 7),
                      Text(
                        '重新加载',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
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
