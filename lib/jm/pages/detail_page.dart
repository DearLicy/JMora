import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_widgets.dart';
import 'login_sheet.dart';
import 'reader_page.dart';

class JmDetailPage extends StatefulWidget {
  const JmDetailPage({super.key, required this.id, this.summary, this.heroTag});

  final String id;
  final JmComicSummary? summary;
  final Object? heroTag;

  @override
  State<JmDetailPage> createState() => _JmDetailPageState();
}

class _JmDetailPageState extends State<JmDetailPage> {
  JmComicDetail? _detail;
  JmReadingPosition? _position;
  String? _error;
  bool _loading = true;
  bool _actionBusy = false;

  @override
  void initState() {
    super.initState();
    _position = context.read<JmAppController>().readingPositionFor(widget.id);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await context.read<JmAppController>().api.getAlbum(
        widget.id,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
      unawaited(
        preloadJmImages(context, [
          detail.coverUrl,
          ...detail.related.map((comic) => comic.coverUrl),
        ], limit: 8),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _read(JmComicDetail detail, [JmChapter? chapter]) async {
    final saved = _position;
    final readId =
        chapter?.id ??
        (saved != null && saved.readId.isNotEmpty ? saved.readId : null) ??
        (detail.series.isNotEmpty ? detail.series.first.id : detail.id);
    final title =
        chapter?.name ??
        (saved != null && saved.readId == readId
            ? saved.chapterTitle
            : detail.displayTitle);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmReaderPage(
          readId: readId,
          albumId: detail.id,
          title: title.isEmpty ? detail.displayTitle : title,
          initialPage: saved != null && saved.readId == readId ? saved.page : 1,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _position = context.read<JmAppController>().readingPositionFor(widget.id);
    });
  }

  Future<void> _toggleFavorite() async {
    final detail = _detail;
    if (detail == null || _actionBusy) return;
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      final logged = await showJmLoginSheet(context);
      if (!logged || !mounted) return;
    }
    setState(() => _actionBusy = true);
    try {
      final result = await controller.api.toggleFavorite(detail.id);
      if (!mounted) return;
      if (!result.success) {
        setState(() => _actionBusy = false);
        showJmMessage(context, result.message, error: true);
        return;
      }
      setState(() {
        _detail = detail.copyWith(isFavorite: result.isFavorite);
        _actionBusy = false;
      });
      showJmMessage(context, result.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _actionBusy = false);
      showJmMessage(context, error.toString(), error: true);
    }
  }

  Future<void> _like() async {
    final detail = _detail;
    if (detail == null || _actionBusy) return;
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      await showJmLoginSheet(context);
      return;
    }
    setState(() => _actionBusy = true);
    try {
      await controller.api.toggleLike(detail.id);
      if (!mounted) return;
      setState(() {
        _detail = detail.copyWith(liked: !detail.liked);
        _actionBusy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _actionBusy = false);
      showJmMessage(context, error.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: SafeArea(child: JmLoading(label: '正在打开漫画')),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: JmErrorState(message: _error!, onRetry: _load),
      );
    }
    final detail = _detail!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _HeroSliver(detail: detail, heroTag: widget.heroTag),
          SliverToBoxAdapter(child: _MetaBlock(detail: detail)),
          SliverToBoxAdapter(
            child: _ActionBlock(
              detail: detail,
              busy: _actionBusy,
              readLabel: _position?.readId.isNotEmpty == true
                  ? (_position!.chapterTitle.isEmpty
                        ? '继续阅读'
                        : '继续 · ${_position!.chapterTitle}')
                  : (detail.isSeries ? '开始阅读' : '继续阅读'),
              onRead: () => _read(detail),
              onFavorite: _toggleFavorite,
              onLike: _like,
              onOpenWeb: () => _openWeb(detail),
            ),
          ),
          if (detail.series.isNotEmpty)
            SliverToBoxAdapter(
              child: _ChapterBlock(
                detail: detail,
                activeReadId: _position?.readId,
                onRead: (chapter) => _read(detail, chapter),
              ),
            ),
          if (detail.related.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 44),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const JmSectionHeader(
                      title: '看过的人也在看',
                      subtitle: '相似作品与作者推荐',
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: detail.related.length > 6
                          ? 6
                          : detail.related.length,
                      gridDelegate: jmComicGridDelegate(
                        maxCrossAxisExtent: 190,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.69,
                      ),
                      itemBuilder: (context, index) {
                        final comic = detail.related[index];
                        return JmComicCard(
                          comic: comic,
                          heroTag: 'jm-related-${comic.id}',
                          onHover: () => context
                              .read<JmAppController>()
                              .api
                              .prefetchAlbum(comic.id),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => JmDetailPage(
                                id: comic.id,
                                summary: comic,
                                heroTag: 'jm-related-${comic.id}',
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 48)),
        ],
      ),
    );
  }

  Future<void> _openWeb(JmComicDetail detail) async {
    final host = context.read<JmAppController>().api.mainWebHost;
    final url = Uri.tryParse('https://$host/album/${detail.id}/');
    if (url != null) await launchUrl(url, mode: LaunchMode.externalApplication);
  }
}

class _HeroSliver extends StatelessWidget {
  const _HeroSliver({required this.detail, this.heroTag});

  final JmComicDetail detail;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 470,
      pinned: true,
      stretch: true,
      backgroundColor: JmColors.night,
      leading: Padding(
        padding: const EdgeInsets.all(7),
        child: _RoundIconButton(
          icon: Icons.arrow_back_ios_new_rounded,
          onTap: () => Navigator.of(context).maybePop(),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.all(7),
          child: _RoundIconButton(icon: Icons.more_horiz_rounded, onTap: () {}),
        ),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final collapsed = constraints.maxHeight < kToolbarHeight + 70;
          return FlexibleSpaceBar(
            collapseMode: CollapseMode.parallax,
            background: Stack(
              fit: StackFit.expand,
              children: [
                JmCoverImage(
                  url: detail.coverUrl,
                  title: detail.displayTitle,
                  radius: 0,
                  fit: BoxFit.cover,
                  heroTag: heroTag,
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.18),
                        Colors.black.withValues(alpha: 0.04),
                        Colors.black.withValues(alpha: 0.82),
                        Theme.of(context).scaffoldBackgroundColor,
                      ],
                      stops: const [0, 0.38, 0.78, 1],
                    ),
                  ),
                ),
                if (!collapsed)
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 22,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (detail.series.isNotEmpty)
                          const JmGlassChip(
                            text: '连载作品',
                            icon: Icons.layers_rounded,
                          ),
                        const SizedBox(height: 10),
                        Text(
                          detail.displayTitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                        if (detail.authors.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            detail.authors.join(' / '),
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.42),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white, size: 19),
      ),
    );
  }
}

class _MetaBlock extends StatelessWidget {
  const _MetaBlock({required this.detail});

  final JmComicDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatPill(
                icon: Icons.remove_red_eye_outlined,
                value: jmCount(detail.totalViews),
                label: '浏览',
              ),
              _StatPill(
                icon: Icons.favorite_border_rounded,
                value: jmCount(detail.likes),
                label: '喜欢',
              ),
              _StatPill(
                icon: Icons.image_outlined,
                value: '${detail.totalPhotos}',
                label: '页',
              ),
              _StatPill(
                icon: Icons.chat_bubble_outline_rounded,
                value: '${detail.commentCount}',
                label: '评论',
              ),
            ],
          ),
          if (detail.description.trim().isNotEmpty) ...[
            const SizedBox(height: 17),
            Text(
              detail.description.trim(),
              style: TextStyle(color: muted, fontSize: 13, height: 1.55),
            ),
          ],
          if (detail.tags.isNotEmpty) ...[
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: detail.tags
                  .take(16)
                  .map((tag) => JmTagChip(text: '#$tag'))
                  .toList(growable: false),
            ),
          ],
          if (detail.works.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '原作 / ${detail.works.take(3).join(' · ')}',
              style: TextStyle(color: muted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: JmColors.accentSoft),
          const SizedBox(width: 5),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.42),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBlock extends StatelessWidget {
  const _ActionBlock({
    required this.detail,
    required this.busy,
    required this.readLabel,
    required this.onRead,
    required this.onFavorite,
    required this.onLike,
    required this.onOpenWeb,
  });

  final JmComicDetail detail;
  final bool busy;
  final String readLabel;
  final VoidCallback onRead;
  final VoidCallback onFavorite;
  final VoidCallback onLike;
  final VoidCallback onOpenWeb;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: busy ? null : onRead,
              icon: const Icon(Icons.auto_stories_rounded),
              label: Text(
                readLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 9),
          _SquareAction(
            icon: detail.isFavorite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: detail.isFavorite ? JmColors.accent : null,
            onTap: onFavorite,
          ),
          const SizedBox(width: 9),
          _SquareAction(
            icon: detail.liked
                ? Icons.thumb_up_alt_rounded
                : Icons.thumb_up_alt_outlined,
            color: detail.liked ? JmColors.gold : null,
            onTap: onLike,
          ),
          const SizedBox(width: 9),
          _SquareAction(icon: Icons.open_in_new_rounded, onTap: onOpenWeb),
        ],
      ),
    );
  }
}

class _SquareAction extends StatelessWidget {
  const _SquareAction({required this.icon, required this.onTap, this.color});

  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 51,
          height: 51,
          child: Icon(
            icon,
            color: color ?? Theme.of(context).colorScheme.onSurface,
            size: 21,
          ),
        ),
      ),
    );
  }
}

class _ChapterBlock extends StatelessWidget {
  const _ChapterBlock({
    required this.detail,
    required this.onRead,
    this.activeReadId,
  });

  final JmComicDetail detail;
  final ValueChanged<JmChapter> onRead;
  final String? activeReadId;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JmSectionHeader(title: '章节', subtitle: '共 ${detail.series.length} 话'),
          const SizedBox(height: 13),
          Container(
            constraints: const BoxConstraints(maxHeight: 330),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 7),
              itemCount: detail.series.length,
              separatorBuilder: (context, index) => Divider(
                height: 1,
                indent: 18,
                endIndent: 18,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.45),
              ),
              itemBuilder: (context, index) {
                final chapter = detail.series[index];
                final active = activeReadId == chapter.id;
                return ListTile(
                  dense: true,
                  onTap: () => onRead(chapter),
                  leading: CircleAvatar(
                    radius: 15,
                    backgroundColor: active
                        ? JmColors.accent
                        : JmColors.accent.withValues(alpha: 0.12),
                    child: Text(
                      active ? '续' : '${chapter.sort}',
                      style: TextStyle(
                        color: active ? Colors.white : JmColors.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  title: Text(
                    chapter.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Icon(
                    active
                        ? Icons.play_circle_fill_rounded
                        : Icons.chevron_right_rounded,
                    color: active ? JmColors.accent : null,
                    size: 19,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
