import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/jm_api.dart';
import '../models/jm_movie_models.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';
import 'detail_page.dart';
import 'video_player_page.dart';

typedef JmMoviePlayerBuilder =
    Widget Function(BuildContext context, JmVideoPlayerPage player);

class JmMovieDetailPage extends StatefulWidget {
  const JmMovieDetailPage({
    super.key,
    required this.id,
    required this.videoType,
    this.summary,
    this.autoPlay = false,
    this.playerBuilder,
  });

  final String id;
  final String videoType;
  final JmMovieSummary? summary;
  final bool autoPlay;
  final JmMoviePlayerBuilder? playerBuilder;

  @override
  State<JmMovieDetailPage> createState() => _JmMovieDetailPageState();
}

class _JmMovieDetailPageState extends State<JmMovieDetailPage> {
  JmMovieDetail? _detail;
  bool _loading = true;
  String? _error;
  bool _autoPlayTriggered = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await context.read<JmApi>().getMovie(
        widget.id,
        videoType: widget.videoType,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
      if (widget.autoPlay &&
          !_autoPlayTriggered &&
          (detail.videoSrc.isNotEmpty || detail.fullUrl.isNotEmpty)) {
        _autoPlayTriggered = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_play());
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _play() async {
    final detail = _detail;
    if (detail == null) return;
    if (detail.videoSrc.isEmpty && detail.fullUrl.isEmpty) {
      showJmMessage(context, '当前影片没有可播放地址', error: true);
      return;
    }
    final nextEpisode = _nextEpisode(detail);
    if (detail.videoSrc.isNotEmpty) {
      final player = JmVideoPlayerPage(
        url: detail.videoSrc,
        title: detail.video.title,
        poster: detail.video.photo,
        fullUrl: detail.fullUrl,
        contentId: detail.video.id.isEmpty ? widget.id : detail.video.id,
        videoType: widget.videoType,
        nextEpisodeTitle: nextEpisode?.title ?? '',
      );
      final decision = await Navigator.of(context).push<JmVideoPlayerDecision>(
        MaterialPageRoute<JmVideoPlayerDecision>(
          builder: (routeContext) =>
              widget.playerBuilder?.call(routeContext, player) ?? player,
        ),
      );
      if (!mounted ||
          decision != JmVideoPlayerDecision.nextEpisode ||
          nextEpisode == null) {
        return;
      }
      unawaited(
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute<void>(
            builder: (_) => JmMovieDetailPage(
              id: nextEpisode.id,
              videoType: widget.videoType,
              summary: nextEpisode,
              autoPlay: true,
              playerBuilder: widget.playerBuilder,
            ),
          ),
        ),
      );
      return;
    }
    if (detail.fullUrl.isNotEmpty) {
      await _openExternal(detail.fullUrl);
    }
  }

  JmMovieSummary? _nextEpisode(JmMovieDetail detail) {
    final series = detail.videoSeries;
    if (series.length < 2) return null;
    var index = series.indexWhere((item) => item.id == detail.video.id);
    if (index < 0) index = series.indexWhere((item) => item.id == widget.id);
    if (index < 0 || index + 1 >= series.length) return null;
    return series[index + 1];
  }

  Future<void> _openExternal(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null) {
      if (mounted) showJmMessage(context, '完整版地址无效', error: true);
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        showJmMessage(context, '无法打开完整版，请稍后重试', error: true);
      }
    } catch (_) {
      if (mounted) showJmMessage(context, '无法打开完整版，请稍后重试', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final summary = detail?.video ?? widget.summary;
    return Scaffold(
      body: _loading && detail == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && detail == null
          ? JmErrorState(message: _error!, onRetry: _load)
          : CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 300,
                  backgroundColor: JmColors.night,
                  leading: IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                    ),
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        JmCoverImage(
                          url: summary?.photo ?? '',
                          title: summary?.title ?? '影片',
                          radius: 0,
                          fit: BoxFit.cover,
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.1),
                                Colors.black.withValues(alpha: 0.76),
                                Theme.of(context).scaffoldBackgroundColor,
                              ],
                              stops: const [0, 0.72, 1],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 46),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary?.title ?? '未命名影片',
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          [
                            if (summary?.date.isNotEmpty == true) summary!.date,
                            if (summary != null && summary.views > 0)
                              '${jmCount(summary.views)} 次观看',
                            if (detail?.factory.isNotEmpty == true)
                              detail!.factory,
                          ].join('  ·  '),
                          style: const TextStyle(
                            color: JmColors.muted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _play,
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('播放影片'),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                            if (detail?.fullUrl.isNotEmpty == true) ...[
                              const SizedBox(width: 9),
                              IconButton.outlined(
                                onPressed: () => _openExternal(detail!.fullUrl),
                                tooltip: '打开完整版',
                                icon: const Icon(Icons.open_in_new_rounded),
                              ),
                            ],
                          ],
                        ),
                        if (detail?.description.isNotEmpty == true) ...[
                          const SizedBox(height: 24),
                          const _SectionTitle('简介'),
                          const SizedBox(height: 8),
                          Text(
                            detail!.description,
                            style: const TextStyle(
                              color: JmColors.muted,
                              fontSize: 12,
                              height: 1.7,
                            ),
                          ),
                        ],
                        if (detail != null &&
                            (detail.characters.isNotEmpty ||
                                detail.girls.isNotEmpty ||
                                detail.tags.isNotEmpty)) ...[
                          const SizedBox(height: 22),
                          const _SectionTitle('标签与信息'),
                          const SizedBox(height: 9),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              if (detail.characters.isNotEmpty)
                                JmGlassChip(
                                  text: detail.characters,
                                  icon: Icons.person_outline_rounded,
                                ),
                              ...detail.girls.map(
                                (item) => JmGlassChip(
                                  text: item,
                                  icon: Icons.star_border_rounded,
                                ),
                              ),
                              ...detail.tags.map(
                                (item) => JmGlassChip(text: '#$item'),
                              ),
                            ],
                          ),
                        ],
                        if (detail != null &&
                            detail.videoSeries.isNotEmpty) ...[
                          const SizedBox(height: 26),
                          _SectionTitle(
                            widget.videoType == 'cos' ? '写真系列' : '影片系列',
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 174,
                            child: ListView.separated(
                              key: const ValueKey('jm-movie-series'),
                              scrollDirection: Axis.horizontal,
                              itemCount: detail.videoSeries.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                final item = detail.videoSeries[index];
                                return SizedBox(
                                  width: 132,
                                  child: _RelatedMovieCard(
                                    movie: item,
                                    onTap: () =>
                                        Navigator.of(context).pushReplacement(
                                          MaterialPageRoute<void>(
                                            builder: (_) => JmMovieDetailPage(
                                              id: item.id,
                                              videoType: widget.videoType,
                                              summary: item,
                                            ),
                                          ),
                                        ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                        if (detail != null &&
                            detail.relatedVideos.isNotEmpty) ...[
                          const SizedBox(height: 26),
                          const _SectionTitle('相关影片'),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 174,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: detail.relatedVideos.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                final item = detail.relatedVideos[index];
                                return SizedBox(
                                  width: 132,
                                  child: _RelatedMovieCard(
                                    movie: item,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => JmMovieDetailPage(
                                          id: item.id,
                                          videoType: widget.videoType,
                                          summary: item,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                        if (detail != null &&
                            detail.originalManga.isNotEmpty) ...[
                          const SizedBox(height: 26),
                          const _SectionTitle('原作漫画'),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 172,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: detail.originalManga.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                final comic = detail.originalManga[index];
                                return SizedBox(
                                  width: 112,
                                  child: JmPressable(
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => JmDetailPage(
                                          id: comic.id,
                                          summary: comic,
                                        ),
                                      ),
                                    ),
                                    borderRadius: BorderRadius.circular(13),
                                    semanticLabel: comic.name,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: JmCoverImage(
                                            url: comic.coverUrl,
                                            title: comic.name,
                                            radius: 13,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          comic.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ],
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
                ),
              ],
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    );
  }
}

class _RelatedMovieCard extends StatelessWidget {
  const _RelatedMovieCard({required this.movie, required this.onTap});

  final JmMovieSummary movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      semanticLabel: movie.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: JmCoverImage(
              url: movie.photo,
              title: movie.title,
              radius: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            movie.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
