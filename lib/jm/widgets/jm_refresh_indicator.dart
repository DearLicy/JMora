import 'package:flutter/material.dart';

import '../theme/jm_theme.dart';

/// Dramora 风格的统一下拉刷新入口。
///
/// iOS 使用 Cupertino 圆形指示器，Android/桌面使用低高度 Material 指示器。
class JmRefreshIndicator extends StatelessWidget {
  const JmRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color = JmColors.accent,
    this.edgeOffset = 8,
    this.displacement = 48,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final Color color;
  final double edgeOffset;
  final double displacement;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      color: color,
      backgroundColor: Theme.of(context).colorScheme.surface,
      displacement: displacement,
      edgeOffset: edgeOffset,
      strokeWidth: 2.2,
      elevation: 0,
      triggerMode: RefreshIndicatorTriggerMode.anywhere,
      child: child,
    );
  }
}
