import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Dramora 风格的可点击区域。
///
/// 统一使用透明度叠色反馈，不使用网页式缩放、水波纹或弹簧动画。
class JmPressable extends StatefulWidget {
  const JmPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.onHover,
    this.enabled = true,
    this.haptic = false,
    this.behavior = HitTestBehavior.opaque,
    this.pressedOpacity = 0.72,
    this.borderRadius,
    this.semanticLabel,
    this.button = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onHover;
  final bool enabled;
  final bool haptic;
  final HitTestBehavior behavior;
  final double pressedOpacity;
  final BorderRadius? borderRadius;
  final String? semanticLabel;
  final bool button;

  @override
  State<JmPressable> createState() => _JmPressableState();
}

class _JmPressableState extends State<JmPressable> {
  bool _pressed = false;

  bool get _interactive =>
      widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  void _setPressed(bool value) {
    if (!_interactive || _pressed == value) return;
    setState(() => _pressed = value);
  }

  void _handleHover(bool value) {
    if (value) widget.onHover?.call();
  }

  void _handleTap() {
    if (!_interactive || widget.onTap == null) return;
    if (widget.haptic) {
      try {
        HapticFeedback.selectionClick();
      } catch (_) {}
    }
    widget.onTap!();
  }

  void _handleLongPress() {
    if (!_interactive || widget.onLongPress == null) return;
    if (widget.haptic) {
      try {
        HapticFeedback.selectionClick();
      } catch (_) {}
    }
    widget.onLongPress!();
  }

  @override
  Widget build(BuildContext context) {
    Widget body = GestureDetector(
      behavior: widget.behavior,
      onTapDown: _interactive ? (_) => _setPressed(true) : null,
      onTapUp: _interactive ? (_) => _setPressed(false) : null,
      onTapCancel: _interactive ? () => _setPressed(false) : null,
      onTap: _interactive ? _handleTap : null,
      onLongPress: _interactive ? _handleLongPress : null,
      child: AnimatedOpacity(
        opacity: _pressed ? widget.pressedOpacity : 1,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );

    if (widget.borderRadius != null) {
      body = ClipRRect(borderRadius: widget.borderRadius!, child: body);
    }

    body = MouseRegion(
      cursor: _interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => _handleHover(true),
      child: body,
    );

    if (widget.semanticLabel != null || widget.button) {
      body = Semantics(
        button: widget.button,
        enabled: _interactive,
        label: widget.semanticLabel,
        child: body,
      );
    }

    return body;
  }
}
