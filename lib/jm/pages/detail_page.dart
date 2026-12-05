import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../auth/jm_app_controller.dart';
import '../auth/jm_preferences_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_comic_folder_manager.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';
import 'community_pages.dart';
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
      unawaited(_warmDetail(detail));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _warmDetail(JmComicDetail detail) async {
    final preferences = context.read<JmPreferencesController>();
    if (!preferences.preloadCovers) return;
    await preloadJmImages(context, [
      detail.coverUrl,
      ...detail.related.map((comic) => comic.coverUrl),
    ], limit: preferences.preloadLimit);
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
          albumTitle: detail.displayTitle,
          coverUrl: detail.coverUrl,
          chapters: detail.series,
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

  Future<void> _moveToFolder(JmComicDetail detail) async {
    if (_actionBusy) return;
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      await showJmLoginSheet(context);
      if (!mounted || !controller.isLoggedIn) return;
    }
    setState(() => _actionBusy = true);
    try {
      final folders = await controller.api.getFavoriteFolders();
      if (!mounted) return;
      setState(() => _actionBusy = false);
      if (folders.isEmpty) {
        showJmMessage(context, '还没有自定义收藏夹，请先在“我的”里创建', error: true);
        return;
      }
      final target = await showJmComicFolderPicker(context, folders: folders);
      if (!mounted || target == null) return;
      setState(() => _actionBusy = true);
      final result = await controller.api.editFavoriteFolder(
        type: 'move',
        folderId: target.id,
        folderName: target.name,
        albumId: detail.id,
      );
      if (!mounted) return;
      if (!result.success) {
        showJmMessage(context, result.message, error: true);
      } else {
        showJmMessage(context, '已移动到「${target.name}」');
      }
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _openComments(JmComicDetail detail) async {
    await showJmCommentsSheet(context, albumId: detail.id);
  }

  Future<void> _openDownload(JmComicDetail detail) async {
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      await showJmLoginSheet(context);
      if (!mounted) return;
    }
    try {
      final info = await controller.api.getAlbumDownload(detail.id);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '官方下载',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  info.message.isEmpty
                      ? '下载资格、章节范围和文件地址由 JM 官方账号决定。'
                      : info.message,
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.56),
                    fontSize: 11.5,
                    height: 1.55,
                  ),
                ),
                if (info.urls.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  for (final url in info.urls)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.download_rounded,
                        color: JmColors.accent,
                      ),
                      title: Text(
                        url,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 17),
                      onTap: () => launchUrl(
                        Uri.parse(url),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('知道了'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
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
    if (MediaQuery.sizeOf(context).width >= JmBreakpoints.expanded) {
      return _DesktopDetailView(
        detail: detail,
        position: _position,
        busy: _actionBusy,
        heroTag: widget.heroTag,
        onRead: () => _read(detail),
        onFavorite: _toggleFavorite,
        onLike: _like,
        onDownload: () => _openDownload(detail),
        onOpenWeb: () => _openWeb(detail),
        onComments: () => _openComments(detail),
        onReadChapter: (chapter) => _read(detail, chapter),
      );
    }
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _HeroSliver(
            detail: detail,
            heroTag: widget.heroTag,
            onMore: () => _showMore(detail),
          ),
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
              onDownload: () => _openDownload(detail),
              onOpenWeb: () => _openWeb(detail),
            ),
          ),
          SliverToBoxAdapter(
            child: _CommentsEntry(
              count: detail.commentCount,
              onTap: () => _openComments(detail),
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

  Future<void> _showMore(JmComicDetail detail) async {
    final host = context.read<JmAppController>().api.mainWebHost;
    final url = 'https://$host/album/${detail.id}/';
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: JmPanel(
            padding: EdgeInsets.zero,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                JmListRow(
                  icon: Icons.link_rounded,
                  title: '复制漫画链接',
                  subtitle: url,
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: url));
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                    if (mounted) showJmMessage(context, '链接已复制');
                  },
                ),
                const JmDivider(),
                JmListRow(
                  icon: Icons.open_in_new_rounded,
                  title: '在浏览器打开',
                  subtitle: '使用默认浏览器访问网页版',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    unawaited(_openWeb(detail));
                  },
                ),
                const JmDivider(),
                JmListRow(
                  icon: Icons.download_outlined,
                  title: '查看官方下载',
                  subtitle: '读取作品页提供的官方下载信息',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    unawaited(_openDownload(detail));
                  },
                ),
                const JmDivider(),
                JmListRow(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: detail.commentCount > 0
                      ? '查看 ${detail.commentCount} 条评论'
                      : '打开评论与讨论',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    unawaited(_openComments(detail));
                  },
                ),
                if (detail.isFavorite) ...[
                  const JmDivider(),
                  JmListRow(
                    icon: Icons.create_new_folder_outlined,
                    title: '移动到收藏夹',
                    subtitle: '选择自定义漫画收藏夹进行归档',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      unawaited(_moveToFolder(detail));
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroSliver extends StatelessWidget {
  const _HeroSliver({required this.detail, required this.onMore, this.heroTag});

  final JmComicDetail detail;
  final VoidCallback onMore;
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
          child: _RoundIconButton(
            icon: Icons.more_horiz_rounded,
            onTap: onMore,
          ),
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
    required this.onDownload,
    required this.onOpenWeb,
  });

  final JmComicDetail detail;
  final bool busy;
  final String readLabel;
  final VoidCallback onRead;
  final VoidCallback onFavorite;
  final VoidCallback onLike;
  final VoidCallback onDownload;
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
          _SquareAction(icon: Icons.download_rounded, onTap: onDownload),
          const SizedBox(width: 9),
          _SquareAction(icon: Icons.open_in_new_rounded, onTap: onOpenWeb),
        ],
      ),
    );
  }
}

class _CommentsEntry extends StatelessWidget {
  const _CommentsEntry({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        child: JmPressable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: JmColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: JmColors.accent,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        count > 0 ? '查看 $count 条评论' : '还没有评论，去看看讨论区',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '评论内容来自 JM 站内用户',
                        style: TextStyle(color: muted, fontSize: 9.5),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 19),
              ],
            ),
          ),
        ),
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
      child: JmPressable(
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

class _DesktopDetailView extends StatelessWidget {
  const _DesktopDetailView({
    required this.detail,
    required this.position,
    required this.busy,
    required this.heroTag,
    required this.onRead,
    required this.onFavorite,
    required this.onLike,
    required this.onDownload,
    required this.onOpenWeb,
    required this.onComments,
    required this.onReadChapter,
  });

  final JmComicDetail detail;
  final JmReadingPosition? position;
  final bool busy;
  final Object? heroTag;
  final VoidCallback onRead;
  final VoidCallback onFavorite;
  final VoidCallback onLike;
  final VoidCallback onDownload;
  final VoidCallback onOpenWeb;
  final VoidCallback onComments;
  final ValueChanged<JmChapter> onReadChapter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final height = MediaQuery.sizeOf(context).height;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF050506) : const Color(0xFFE9E9EC),
      body: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: dark ? const Color(0xFF050506) : const Color(0xFFE9E9EC),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 1180,
                    maxHeight: height - 36,
                  ),
                  child: Material(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(24),
                    clipBehavior: Clip.antiAlias,
                    elevation: 0,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 6,
                          child: _DesktopMedia(
                            detail: detail,
                            heroTag: heroTag,
                          ),
                        ),
                        SizedBox(
                          width: 430,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                            children: [
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () =>
                                        Navigator.maybePop(context),
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    onPressed: onOpenWeb,
                                    icon: const Icon(
                                      Icons.open_in_new_rounded,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              _DesktopTitle(detail: detail),
                              const SizedBox(height: 16),
                              _ActionBlock(
                                detail: detail,
                                busy: busy,
                                readLabel: position?.readId.isNotEmpty == true
                                    ? (position!.chapterTitle.isEmpty
                                          ? '继续阅读'
                                          : '继续 · ${position!.chapterTitle}')
                                    : (detail.isSeries ? '开始阅读' : '继续阅读'),
                                onRead: onRead,
                                onFavorite: onFavorite,
                                onLike: onLike,
                                onDownload: onDownload,
                                onOpenWeb: onOpenWeb,
                              ),
                              _CommentsEntry(
                                count: detail.commentCount,
                                onTap: onComments,
                              ),
                              if (detail.series.isNotEmpty)
                                _ChapterBlock(
                                  detail: detail,
                                  activeReadId: position?.readId,
                                  onRead: onReadChapter,
                                ),
                              if (detail.related.isNotEmpty) ...[
                                const SizedBox(height: 26),
                                const JmSectionHeader(
                                  title: '更多相关',
                                  subtitle: '看完这本，还可以继续探索',
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 190,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: detail.related.length > 8
                                        ? 8
                                        : detail.related.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(width: 10),
                                    itemBuilder: (context, index) {
                                      final comic = detail.related[index];
                                      return SizedBox(
                                        width: 124,
                                        child: JmComicCard(
                                          comic: comic,
                                          compact: true,
                                          heroTag:
                                              'jm-desktop-related-${comic.id}',
                                          onHover: () => context
                                              .read<JmAppController>()
                                              .api
                                              .prefetchAlbum(comic.id),
                                          onTap: () => Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => JmDetailPage(
                                                id: comic.id,
                                                summary: comic,
                                                heroTag:
                                                    'jm-desktop-related-${comic.id}',
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopMedia extends StatelessWidget {
  const _DesktopMedia({required this.detail, required this.heroTag});

  final JmComicDetail detail;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        JmBrowserImage(
          url: detail.coverUrl,
          fit: BoxFit.cover,
          placeholder: const ColoredBox(color: JmColors.ink),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0x44000000), Color(0xCC0B0A0C), Color(0xF20A090C)],
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(36, 28, 36, 72),
            child: AspectRatio(
              aspectRatio: 0.69,
              child: JmCoverImage(
                url: detail.coverUrl,
                title: detail.displayTitle,
                radius: 22,
                heroTag: heroTag,
              ),
            ),
          ),
        ),
        Positioned(
          left: 28,
          right: 28,
          bottom: 25,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Text(
                  'JMORIGINAL',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'JM${detail.id}',
                style: const TextStyle(color: Colors.white54, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DesktopTitle extends StatelessWidget {
  const _DesktopTitle({required this.detail});

  final JmComicDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          detail.displayTitle,
          style: const TextStyle(
            fontSize: 25,
            height: 1.2,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          detail.authors.isEmpty ? '未知作者' : detail.authors.join(' / '),
          style: TextStyle(color: muted, fontSize: 11.5),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _DesktopStat(
              icon: Icons.visibility_outlined,
              value: detail.totalViews,
            ),
            const SizedBox(width: 12),
            _DesktopStat(
              icon: Icons.favorite_border_rounded,
              value: detail.likes,
            ),
            const SizedBox(width: 12),
            _DesktopStat(
              icon: Icons.chat_bubble_outline_rounded,
              value: detail.commentCount,
            ),
          ],
        ),
        if (detail.tags.isNotEmpty) ...[
          const SizedBox(height: 13),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: detail.tags
                .take(10)
                .map((tag) => JmTagChip(text: tag))
                .toList(growable: false),
          ),
        ],
        if (detail.description.trim().isNotEmpty) ...[
          const SizedBox(height: 15),
          Text(
            detail.description.replaceAll(RegExp(r'<[^>]+>'), ' ').trim(),
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: muted, fontSize: 11.5, height: 1.65),
          ),
        ],
      ],
    );
  }
}

class _DesktopStat extends StatelessWidget {
  const _DesktopStat({required this.icon, required this.value});

  final IconData icon;
  final int value;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.48);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: muted),
        const SizedBox(width: 4),
        Text('$value', style: TextStyle(color: muted, fontSize: 10.5)),
      ],
    );
  }
}
