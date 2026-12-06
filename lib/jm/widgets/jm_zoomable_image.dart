import 'package:flutter/material.dart';

/// Native reader image surface: double tap toggles a focused zoom, pinch stays
/// between [minScale] and [maxScale], and a reset token lets the owning page
/// reset the transform without holding a GlobalKey.
class JmZoomableImage extends StatefulWidget {
  const JmZoomableImage({
    super.key,
    required this.child,
    this.onTapPosition,
    this.onZoomChanged,
    this.resetToken = 0,
    this.minScale = 1,
    this.maxScale = 4,
    this.doubleTapScale = 2.5,
  });

  final Widget child;
  final ValueChanged<Offset>? onTapPosition;
  final ValueChanged<double>? onZoomChanged;
  final int resetToken;
  final double minScale;
  final double maxScale;
  final double doubleTapScale;

  @override
  State<JmZoomableImage> createState() => _JmZoomableImageState();
}

class _JmZoomableImageState extends State<JmZoomableImage>
    with SingleTickerProviderStateMixin {
  final TransformationController _transform = TransformationController();
  late final AnimationController _zoomController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  Animation<Matrix4>? _zoomAnimation;
  Offset _tapPosition = Offset.zero;
  Offset _doubleTapPosition = Offset.zero;

  @override
  void initState() {
    super.initState();
    _zoomController.addListener(_onZoomTick);
    _zoomController.addStatusListener(_onZoomStatus);
  }

  @override
  void didUpdateWidget(covariant JmZoomableImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetToken != widget.resetToken) _resetZoom();
  }

  @override
  void dispose() {
    _zoomController
      ..removeListener(_onZoomTick)
      ..removeStatusListener(_onZoomStatus)
      ..dispose();
    _transform.dispose();
    super.dispose();
  }

  void _onZoomTick() {
    final animation = _zoomAnimation;
    if (animation != null) _transform.value = animation.value;
  }

  void _onZoomStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _notifyZoom();
  }

  void _handleInteractionStart(ScaleStartDetails details) {
    _zoomController.stop();
  }

  void _notifyZoom() {
    widget.onZoomChanged?.call(_transform.value.getMaxScaleOnAxis());
  }

  void _toggleZoom() {
    final current = _transform.value.getMaxScaleOnAxis();
    if (current > widget.minScale + 0.01) {
      _animateZoom(Matrix4.identity(), widget.minScale);
      return;
    }
    final scale = widget.doubleTapScale;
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
    widget.onZoomChanged?.call(scale);
  }

  void _resetZoom() {
    _zoomController.stop();
    _transform.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) => _tapPosition = event.localPosition,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onTapPosition?.call(_tapPosition),
        onDoubleTapDown: (details) {
          _doubleTapPosition = details.localPosition;
        },
        onDoubleTap: _toggleZoom,
        child: InteractiveViewer(
          transformationController: _transform,
          minScale: widget.minScale,
          maxScale: widget.maxScale,
          panEnabled: true,
          scaleEnabled: true,
          onInteractionStart: _handleInteractionStart,
          onInteractionUpdate: (_) => _notifyZoom(),
          onInteractionEnd: (_) => _notifyZoom(),
          child: widget.child,
        ),
      ),
    );
  }
}
