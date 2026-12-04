import 'package:flutter/material.dart';

import '../models/jm_models.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import 'jm_browser_image.dart';
import 'jm_pressable.dart';

class JmCoverImage extends StatelessWidget {
  const JmCoverImage({
    super.key,
    required this.url,
    required this.title,
    this.radius = 18,
    this.fit = BoxFit.cover,
    this.heroTag,
  });

  final String url;
  final String title;
  final double radius;
  final BoxFit fit;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final placeholder = _CoverPlaceholder(title: title);
    final loading = Stack(
      fit: StackFit.expand,
      children: [placeholder, const _Shimmer()],
    );
    final image = url.trim().isEmpty
        ? placeholder
        : JmBrowserImage(
            url: url,
            fit: fit,
            placeholder: placeholder,
            loadingPlaceholder: loading,
            errorPlaceholder: placeholder,
            borderRadius: BorderRadius.circular(radius),
          );
    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: image,
    );
    final tag = heroTag;
    if (tag == null) return clipped;
    return Hero(tag: tag, child: clipped);
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final first = title.trim().isEmpty ? 'J' : title.trim().characters.first;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B2427), Color(0xFF6A2C29), Color(0xFF201B22)],
        ),
      ),
      child: Center(
        child: Text(
          first,
          style: const TextStyle(
            color: Colors.white30,
            fontSize: 42,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _Shimmer extends StatefulWidget {
  const _Shimmer();

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final alignment = Alignment(-1.8 + _controller.value * 3.6, 0);
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: alignment,
              end: Alignment(alignment.x + 1.0, 0),
              colors: const [
                Colors.transparent,
                Color(0x22FFFFFF),
                Colors.transparent,
              ],
            ),
          ),
        );
      },
    );
  }
}

class JmComicCard extends StatelessWidget {
  const JmComicCard({
    super.key,
    required this.comic,
    required this.onTap,
    this.onHover,
    this.onLongPress,
    this.heroTag,
    this.compact = false,
  });

  final JmComicSummary comic;
  final VoidCallback onTap;
  final VoidCallback? onHover;
  final VoidCallback? onLongPress;
  final Object? heroTag;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(compact ? 15 : 19);
    final image = JmCoverImage(
      url: comic.coverUrl,
      title: comic.displayTitle,
      radius: compact ? 15 : 19,
      heroTag: heroTag,
    );
    return Semantics(
      button: true,
      label: comic.displayTitle,
      child: JmPressable(
        onTap: onTap,
        onHover: onHover,
        onLongPress: onLongPress,
        borderRadius: radius,
        hoverScale: 1.018,
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              image,
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0x12000000),
                      Color(0xE6000000),
                    ],
                    stops: [0.35, 0.62, 1],
                  ),
                ),
              ),
              if (comic.category.isNotEmpty)
                Positioned(
                  top: 9,
                  left: 9,
                  child: JmGlassChip(
                    text: comic.subCategory.isNotEmpty
                        ? comic.subCategory
                        : comic.category,
                    icon: Icons.auto_awesome_rounded,
                  ),
                ),
              if (comic.isFavorite)
                const Positioned(
                  top: 9,
                  right: 9,
                  child: JmGlassChip(text: '已收藏', icon: Icons.favorite_rounded),
                ),
              Positioned(
                left: compact ? 9 : 12,
                right: compact ? 9 : 12,
                bottom: compact ? 9 : 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comic.displayTitle,
                      maxLines: compact ? 2 : 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 12.5 : 14.5,
                        height: 1.22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.15,
                      ),
                    ),
                    if (comic.author.isNotEmpty && !compact) ...[
                      const SizedBox(height: 4),
                      Text(
                        comic.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                    if (comic.updateAt > 0 && !compact) ...[
                      const SizedBox(height: 3),
                      Text(
                        jmRelativeDate(comic.updateAt),
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class JmGlassChip extends StatelessWidget {
  const JmGlassChip({super.key, required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: JmColors.gold, size: 12),
              const SizedBox(width: 3),
            ],
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class JmSectionHeader extends StatelessWidget {
  const JmSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.48),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(foregroundColor: JmColors.accent),
            child: Text(action!),
          ),
      ],
    );
  }
}

class JmTagChip extends StatelessWidget {
  const JmTagChip({
    super.key,
    required this.text,
    this.onTap,
    this.active = false,
  });

  final String text;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.72);
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? JmColors.accent
              : (Theme.of(context).brightness == Brightness.dark
                    ? JmColors.surfaceHigh
                    : Colors.white),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? JmColors.accent : Theme.of(context).dividerColor,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: active ? Colors.white : muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class JmEmptyState extends StatelessWidget {
  const JmEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.auto_stories_rounded,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.48);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                color: JmColors.accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: JmColors.accent, size: 32),
            ),
            const SizedBox(height: 18),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, height: 1.5),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class JmLoading extends StatelessWidget {
  const JmLoading({super.key, this.label = '正在加载'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 25,
            height: 25,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: JmColors.accent,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: JmColors.muted),
          ),
        ],
      ),
    );
  }
}

class JmSkeletonBox extends StatelessWidget {
  const JmSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: theme.colorScheme.surfaceContainerHigh),
            const _Shimmer(),
          ],
        ),
      ),
    );
  }
}

class JmErrorState extends StatelessWidget {
  const JmErrorState({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return JmEmptyState(
      icon: Icons.cloud_off_rounded,
      title: '网络没有接住这次请求',
      message: message,
      action: FilledButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('重新加载'),
      ),
    );
  }
}

void showJmMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: error ? JmColors.accentSoft : JmColors.mint,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}
