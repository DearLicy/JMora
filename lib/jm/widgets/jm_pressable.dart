import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class JmPressable extends StatefulWidget {
  const JmPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.onHover,
    this.borderRadius,
    this.pressedScale = 0.972,
    this.hoverScale = 1.012,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onHover;
  final BorderRadius? borderRadius;
  final double pressedScale;
  final double hoverScale;
  final bool haptic;

  @override
  State<JmPressable> createState() => _JmPressableState();
}

class _JmPressableState extends State<JmPressable> {
  bool _pressed = false;
  bool _hovered = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null || widget.onLongPress != null;
    final child = AnimatedScale(
      scale: _pressed
          ? widget.pressedScale
          : _hovered && interactive
          ? widget.hoverScale
          : 1,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: _pressed ? 0.88 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) {
        if (!interactive) return;
        setState(() => _hovered = true);
        widget.onHover?.call();
      },
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: interactive ? (_) => _setPressed(true) : null,
        onTapCancel: interactive ? () => _setPressed(false) : null,
        onTapUp: interactive ? (_) => _setPressed(false) : null,
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic) HapticFeedback.selectionClick();
                widget.onTap!();
              },
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                if (widget.haptic) HapticFeedback.mediumImpact();
                widget.onLongPress!();
              },
        child: child,
      ),
    );
  }
}
