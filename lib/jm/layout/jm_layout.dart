import 'package:flutter/material.dart';

abstract final class JmBreakpoints {
  static const double compact = 600;
  static const double expanded = 920;
  static const double wide = 1280;
}

class JmContentFrame extends StatelessWidget {
  const JmContentFrame({super.key, required this.child, this.maxWidth = 1520});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

SliverGridDelegateWithMaxCrossAxisExtent jmComicGridDelegate({
  double maxCrossAxisExtent = 218,
  double mainAxisSpacing = 13,
  double crossAxisSpacing = 13,
  double childAspectRatio = 0.67,
}) {
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: maxCrossAxisExtent,
    mainAxisSpacing: mainAxisSpacing,
    crossAxisSpacing: crossAxisSpacing,
    childAspectRatio: childAspectRatio,
  );
}
