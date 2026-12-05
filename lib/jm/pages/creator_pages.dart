import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/jm_api.dart';
import '../layout/jm_layout.dart';
import '../models/jm_creator_models.dart';
import '../services/jm_image_preload.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_refresh_indicator.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';

class JmCreatorsPage extends StatefulWidget {
  const JmCreatorsPage({super.key, this.initialSection = 0});

  /// 0 = authors, 1 = works.
  final int initialSection;

  @override
  State<JmCreatorsPage> createState() => _JmCreatorsPageState();
}

class _JmCreatorsPageState extends State<JmCreatorsPage> {
  final _scroll = ScrollController();
  late int _section = widget.initialSection.clamp(0, 1);

  List<JmCreatorAuthor> _authors = const [];
  int _authorPage = 0;
  int _authorTotal = 0;
  bool _authorsLoading = true;
  bool _authorsLoadingMore = false;
  bool _authorsHasMore = true;
  String? _authorsError;
  String? _authorsLoadMoreError;
  int _authorEpoch = 0;

  List<JmCreatorWork> _works = const [];
  JmCreatorFilters _workFilters = const JmCreatorFilters(
    languages: [],
    sources: [],
  );
  int _workPage = 0;
  int _workTotal = 0;
  bool _worksLoading = false;
  bool _worksLoadingMore = false;
  bool _worksHasMore = true;
  bool _worksLoaded = false;
  String _workSource = '';
  String? _worksError;
  String? _worksLoadMoreError;
  int _workEpoch = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadAuthors(reset: true);
    if (_section == 1) _loadWorks(reset: true);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels < _scroll.position.maxScrollExtent - 520) {
      return;
    }
    if (_section == 0) {
      if (_authorsLoading ||
          _authorsLoadingMore ||
          _authorsLoadMoreError != null) {
        return;
      }
      unawaited(_loadAuthors());
    } else {
      if (_worksLoading || _worksLoadingMore || _worksLoadMoreError != null) {
        return;
      }
      unawaited(_loadWorks());
    }
  }

  Future<void> _loadAuthors({bool reset = false}) async {
    if (_authorsLoadingMore || (!reset && !_authorsHasMore)) return;
    final nextPage = reset ? 1 : _authorPage + 1;
    final epoch = ++_authorEpoch;
    setState(() {
      if (reset) {
        _authorsLoading = true;
        _authorsError = null;
        _authorsLoadMoreError = null;
      } else {
        _authorsLoadingMore = true;
        _authorsLoadMoreError = null;
      }
    });
    try {
      final page = await context.read<JmApi>().getCreatorAuthors(
        page: nextPage,
      );
      if (!mounted || epoch != _authorEpoch) return;
      final merged = reset
          ? page.items
          : _mergeById(_authors, page.items, (item) => item.id);
      setState(() {
        _authors = merged;
        _authorPage = nextPage;
        _authorTotal = page.total;
        _authorsLoading = false;
        _authorsLoadingMore = false;
        _authorsHasMore =
            page.items.isNotEmpty &&
            (page.total <= 0 || merged.length < page.total);
      });
      unawaited(
        preloadJmImages(
          context,
          _authors.map((item) => item.avatar),
          limit: 16,
        ),
      );
    } catch (error) {
      if (!mounted || epoch != _authorEpoch) return;
      setState(() {
        _authorsLoading = false;
        _authorsLoadingMore = false;
        if (reset) {
          _authorsError = error.toString();
        } else {
          _authorsLoadMoreError = error.toString();
        }
      });
    }
  }

  Future<void> _loadWorks({bool reset = false}) async {
    if (_worksLoadingMore || (!reset && !_worksHasMore)) return;
    final nextPage = reset ? 1 : _workPage + 1;
    final epoch = ++_workEpoch;
    setState(() {
      _worksLoaded = true;
      if (reset) {
        _worksLoading = true;
        _worksError = null;
        _worksLoadMoreError = null;
      } else {
        _worksLoadingMore = true;
        _worksLoadMoreError = null;
      }
    });
    try {
      final page = await context.read<JmApi>().getCreatorWorks(
        page: nextPage,
        source: _workSource,
      );
      if (!mounted || epoch != _workEpoch) return;
      final merged = reset
          ? page.items
          : _mergeById(_works, page.items, (item) => item.id);
      setState(() {
        _works = merged;
        _workFilters = page.filters.isEmpty ? _workFilters : page.filters;
        _workPage = nextPage;
        _workTotal = page.total;
        _worksLoading = false;
        _worksLoadingMore = false;
        _worksHasMore =
            page.items.isNotEmpty &&
            (page.total <= 0 || merged.length < page.total);
      });
      unawaited(
        preloadJmImages(context, _works.map((item) => item.image), limit: 16),
      );
    } catch (error) {
      if (!mounted || epoch != _workEpoch) return;
      setState(() {
        _worksLoading = false;
        _worksLoadingMore = false;
        if (reset) {
          _worksError = error.toString();
        } else {
          _worksLoadMoreError = error.toString();
        }
      });
    }
  }

  Future<void> _selectSection(int section) async {
    if (_section == section) return;
    setState(() {
      _section = section;
      _authorsLoadMoreError = null;
      _worksLoadMoreError = null;
    });
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
    if (section == 1 && !_worksLoaded) {
      await _loadWorks(reset: true);
    }
  }

  Future<void> _selectSource(String source) async {
    if (_workSource == source) return;
    setState(() {
      _workSource = source;
      _works = const [];
      _workPage = 0;
      _workTotal = 0;
      _worksHasMore = true;
      _worksLoaded = false;
      _worksError = null;
      _worksLoadMoreError = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await _loadWorks(reset: true);
  }

  void _openAuthor(JmCreatorAuthor author) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmCreatorDetailPage(
          creatorId: author.id,
          initialName: author.name,
          initialAvatar: author.avatar,
        ),
      ),
    );
  }

  void _openWork(JmCreatorWork work) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmCreatorWorkPage(workId: work.id, summary: work),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authors = _section == 0;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('创作库'),
            Text(
              '作者、作品与官方创作动态',
              style: TextStyle(
                color: context.jmMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1280,
          child: JmRefreshIndicator(
            color: JmColors.accent,
            onRefresh: () =>
                authors ? _loadAuthors(reset: true) : _loadWorks(reset: true),
            child: CustomScrollView(
              controller: _scroll,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(child: _buildIntro(context)),
                SliverToBoxAdapter(child: _buildSectionSwitch(context)),
                if (_section == 1 && _workFilters.sources.isNotEmpty)
                  SliverToBoxAdapter(child: _buildSourceFilters(context)),
                if (authors)
                  ..._buildAuthorSlivers(context)
                else
                  ..._buildWorkSlivers(context),
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntro(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: JmPanel(
        color: context.jmSurfaceMuted,
        border: false,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: JmColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: JmColors.accent,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '浏览创作者的公开作品与更新。图片来源和正文来自官方创作库，不展示广告。',
                style: TextStyle(
                  color: context.jmMuted,
                  fontSize: 11.5,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionSwitch(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: JmSegmentedControl<int>(
        selected: _section,
        onChanged: (value) => unawaited(_selectSection(value)),
        segments: const [
          JmSegment(value: 0, label: '作者', icon: Icons.people_outline_rounded),
          JmSegment(
            value: 1,
            label: '创作',
            icon: Icons.collections_bookmark_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildSourceFilters(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 3),
      child: SizedBox(
        height: 38,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _workFilters.sources.length + 1,
          separatorBuilder: (_, _) => const SizedBox(width: 7),
          itemBuilder: (context, index) {
            final source = index == 0
                ? const JmCreatorFilterOption(value: '', label: '全部来源')
                : _workFilters.sources[index - 1];
            return JmTagChip(
              text: source.label,
              active: source.value == _workSource,
              onTap: () => unawaited(_selectSource(source.value)),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildAuthorSlivers(BuildContext context) {
    if (_authorsLoading && _authors.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: true,
          child: JmLoading(label: '正在加载创作者'),
        ),
      ];
    }
    if (_authorsError != null && _authors.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: true,
          child: JmErrorState(
            message: _authorsError!,
            onRetry: () => _loadAuthors(reset: true),
          ),
        ),
      ];
    }
    if (_authors.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: true,
          child: JmEmptyState(
            title: '暂时没有创作者',
            message: '稍后刷新，或去“创作”看看最新作品。',
            icon: Icons.people_outline_rounded,
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        sliver: SliverGrid.builder(
          itemCount: _authors.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 360,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.78,
          ),
          itemBuilder: (context, index) {
            final author = _authors[index];
            return _CreatorAuthorCard(
              key: ValueKey('jm-creator-author-${author.id}'),
              author: author,
              onTap: () => _openAuthor(author),
            );
          },
        ),
      ),
      SliverToBoxAdapter(
        child: _PaginationFooter(
          total: _authorTotal,
          count: _authors.length,
          loading: _authorsLoadingMore,
          hasMore: _authorsHasMore,
          error: _authorsLoadMoreError,
          onRetry: () => _loadAuthors(),
        ),
      ),
    ];
  }

  List<Widget> _buildWorkSlivers(BuildContext context) {
    if (_worksLoading && _works.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: true,
          child: JmLoading(label: '正在加载创作作品'),
        ),
      ];
    }
    if (_worksError != null && _works.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: true,
          child: JmErrorState(
            message: _worksError!,
            onRetry: () => _loadWorks(reset: true),
          ),
        ),
      ];
    }
    if (_works.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: true,
          child: JmEmptyState(
            title: '这个来源暂时没有作品',
            message: '换一个来源，或回到作者列表继续浏览。',
            icon: Icons.collections_bookmark_outlined,
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        sliver: SliverGrid.builder(
          itemCount: _works.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 190,
            mainAxisSpacing: 16,
            crossAxisSpacing: 12,
            childAspectRatio: 0.66,
          ),
          itemBuilder: (context, index) {
            final work = _works[index];
            return _CreatorWorkCard(
              key: ValueKey('jm-creator-work-${work.id}'),
              work: work,
              onTap: () => _openWork(work),
            );
          },
        ),
      ),
      SliverToBoxAdapter(
        child: _PaginationFooter(
          total: _workTotal,
          count: _works.length,
          loading: _worksLoadingMore,
          hasMore: _worksHasMore,
          error: _worksLoadMoreError,
          onRetry: () => _loadWorks(),
        ),
      ),
    ];
  }
}

class JmCreatorDetailPage extends StatefulWidget {
  const JmCreatorDetailPage({
    super.key,
    required this.creatorId,
    this.initialName = '',
    this.initialAvatar = '',
  });

  final String creatorId;
  final String initialName;
  final String initialAvatar;

  @override
  State<JmCreatorDetailPage> createState() => _JmCreatorDetailPageState();
}

class _JmCreatorDetailPageState extends State<JmCreatorDetailPage> {
  JmCreatorProfile? _profile;
  bool _loading = true;
  String? _error;
  String _language = '';
  String _source = '';
  int _epoch = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final epoch = ++_epoch;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await context.read<JmApi>().getCreatorProfile(
        creatorId: widget.creatorId,
        language: _language,
        source: _source,
      );
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _profile = profile;
        _loading = false;
      });
      unawaited(
        preloadJmImages(
          context,
          profile.relatedWorks.map((item) => item.image),
          limit: 16,
        ),
      );
    } catch (error) {
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _changeLanguage(String value) async {
    if (_language == value) return;
    setState(() {
      _language = value;
      _profile = null;
    });
    await _load();
  }

  Future<void> _changeSource(String value) async {
    if (_source == value) return;
    setState(() {
      _source = value;
      _profile = null;
    });
    await _load();
  }

  Future<void> _openSponsor(JmCreatorSponsor sponsor) async {
    if (!sponsor.canOpen) return;
    final uri = Uri.tryParse(sponsor.url);
    if (uri == null) return;
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        showJmMessage(context, '没有找到可以打开的外部链接', error: true);
      }
    } catch (_) {
      if (mounted) showJmMessage(context, '外部链接打开失败', error: true);
    }
  }

  void _openWork(JmCreatorWork work) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmCreatorWorkPage(workId: work.id, summary: work),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          profile?.authorName.isNotEmpty == true
              ? profile!.authorName
              : widget.initialName.isEmpty
              ? '作者主页'
              : widget.initialName,
        ),
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1180,
          child: RefreshIndicator(
            color: JmColors.accent,
            onRefresh: _load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                    child: _CreatorProfileHeader(
                      profile: profile,
                      fallbackName: widget.initialName,
                      fallbackAvatar: widget.initialAvatar,
                    ),
                  ),
                ),
                if (profile != null && !profile.filters.isEmpty)
                  SliverToBoxAdapter(child: _buildFilters(context, profile)),
                if (profile?.sponsors.isNotEmpty == true)
                  SliverToBoxAdapter(
                    child: _buildSponsors(context, profile!.sponsors),
                  ),
                if (_loading)
                  const SliverFillRemaining(
                    hasScrollBody: true,
                    child: JmLoading(label: '正在加载作者作品'),
                  )
                else if (_error != null)
                  SliverFillRemaining(
                    hasScrollBody: true,
                    child: JmErrorState(message: _error!, onRetry: _load),
                  )
                else if (profile == null || profile.relatedWorks.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: true,
                    child: JmEmptyState(
                      title: '还没有公开作品',
                      message: '这个作者暂时没有可显示的创作。',
                      icon: Icons.collections_bookmark_outlined,
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                      child: JmSectionHeading(
                        title: '作品',
                        subtitle: '${profile.relatedWorks.length} 个公开创作',
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    sliver: SliverGrid.builder(
                      itemCount: profile.relatedWorks.length,
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 190,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.66,
                          ),
                      itemBuilder: (context, index) {
                        final work = profile.relatedWorks[index];
                        return _CreatorWorkCard(
                          key: ValueKey('jm-creator-detail-work-${work.id}'),
                          work: work,
                          onTap: () => _openWork(work),
                        );
                      },
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context, JmCreatorProfile profile) {
    final filters = profile.filters;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (filters.languages.isNotEmpty) ...[
            _FilterLabel(
              label: '语言',
              value: _language.isEmpty ? '全部' : _language,
            ),
            const SizedBox(height: 7),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: filters.languages.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 7),
                itemBuilder: (context, index) {
                  final value = index == 0 ? '' : filters.languages[index - 1];
                  return JmTagChip(
                    text: index == 0 ? '全部语言' : value,
                    active: _language == value,
                    onTap: () => unawaited(_changeLanguage(value)),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (filters.sources.isNotEmpty) ...[
            _FilterLabel(label: '来源', value: _source.isEmpty ? '全部' : _source),
            const SizedBox(height: 7),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: filters.sources.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 7),
                itemBuilder: (context, index) {
                  final option = index == 0
                      ? const JmCreatorFilterOption(value: '', label: '全部来源')
                      : filters.sources[index - 1];
                  return JmTagChip(
                    text: option.label,
                    active: _source == option.value,
                    onTap: () => unawaited(_changeSource(option.value)),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSponsors(BuildContext context, List<JmCreatorSponsor> sponsors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JmSectionHeading(title: '支持作者', subtitle: '前往作者公开的赞助平台'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final sponsor in sponsors)
                JmPressable(
                  onTap: sponsor.canOpen
                      ? () => unawaited(_openSponsor(sponsor))
                      : null,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: context.jmSurfaceMuted,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.open_in_new_rounded,
                          size: 15,
                          color: JmColors.accent,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          sponsor.title,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class JmCreatorWorkPage extends StatefulWidget {
  const JmCreatorWorkPage({super.key, required this.workId, this.summary});

  final String workId;
  final JmCreatorWork? summary;

  @override
  State<JmCreatorWorkPage> createState() => _JmCreatorWorkPageState();
}

class _JmCreatorWorkPageState extends State<JmCreatorWorkPage> {
  JmCreatorWorkDetail? _detail;
  JmCreatorWorkInfo? _info;
  bool _loading = true;
  String? _error;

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
    final api = context.read<JmApi>();
    final detailFuture = api.getCreatorWorkDetail(workId: widget.workId);
    final infoFuture = () async {
      try {
        return await api.getCreatorWorkInfo(workId: widget.workId);
      } catch (_) {
        return null;
      }
    }();
    JmCreatorWorkDetail? detail;
    Object? detailError;
    try {
      detail = await detailFuture;
    } catch (error) {
      detailError = error;
    }
    final info = await infoFuture;
    if (!mounted) return;
    if (detail == null) {
      setState(() {
        _loading = false;
        _error = detailError?.toString() ?? '作品内容读取失败';
      });
      return;
    }
    setState(() {
      _detail = detail;
      _info = info;
      _loading = false;
    });
  }

  void _openGallery(int initialIndex) {
    final images = _detail?.images ?? const <JmCreatorImage>[];
    if (images.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JmCreatorGalleryPage(
          images: images,
          initialIndex: initialIndex,
          title: _detail?.name ?? widget.summary?.title ?? '创作作品',
        ),
      ),
    );
  }

  void _openRelated(JmCreatorWork work) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => JmCreatorWorkPage(workId: work.id, summary: work),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final summary = widget.summary;
    final related = detail?.relatedWorks ?? _info?.relatedWorks ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(detail?.name ?? summary?.title ?? '创作作品')),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1040,
          child: _loading
              ? const JmLoading(label: '正在读取作品内容')
              : _error != null
              ? JmErrorState(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  color: JmColors.accent,
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    children: [
                      _WorkHero(
                        detail: detail,
                        summary: summary,
                        onOpenGallery:
                            detail != null && detail.images.isNotEmpty
                            ? () => _openGallery(0)
                            : null,
                      ),
                      if (detail != null && detail.plainContent.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        JmPanel(
                          padding: const EdgeInsets.all(18),
                          child: SelectableText(
                            detail.plainContent,
                            style: TextStyle(
                              color: context.jmOnSurface.withValues(
                                alpha: 0.76,
                              ),
                              fontSize: 13,
                              height: 1.7,
                            ),
                          ),
                        ),
                      ],
                      if (detail != null && detail.images.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const JmSectionHeading(
                          title: '作品图片',
                          subtitle: '点击进入沉浸式阅读',
                        ),
                        const SizedBox(height: 10),
                        _WorkImageStrip(
                          images: detail.images,
                          onTap: _openGallery,
                        ),
                      ],
                      if (related.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        const JmSectionHeading(
                          title: '相关作品',
                          subtitle: '同一作者与创作库推荐',
                        ),
                        const SizedBox(height: 10),
                        _RelatedWorkGrid(works: related, onTap: _openRelated),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class JmCreatorGalleryPage extends StatefulWidget {
  const JmCreatorGalleryPage({
    super.key,
    required this.images,
    this.initialIndex = 0,
    this.title = '作品浏览',
  });

  final List<JmCreatorImage> images;
  final int initialIndex;
  final String title;

  @override
  State<JmCreatorGalleryPage> createState() => _JmCreatorGalleryPageState();
}

class _JmCreatorGalleryPageState extends State<JmCreatorGalleryPage> {
  late final PageController _controller = PageController(
    initialPage: widget.images.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.images.length - 1),
  );
  late int _index = widget.images.isEmpty
      ? 0
      : widget.initialIndex.clamp(0, widget.images.length - 1);
  bool _controlsVisible = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
  }

  void _goTo(int target) {
    if (target < 0 || target >= widget.images.length) return;
    _controller.animateToPage(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(child: Center(child: Text('没有可浏览的图片'))),
      );
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleControls,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: widget.images.length,
              onPageChanged: (value) => setState(() => _index = value),
              itemBuilder: (context, index) {
                final image = widget.images[index];
                return InteractiveViewer(
                  minScale: 0.85,
                  maxScale: 4,
                  child: Center(
                    child: JmBrowserImage(
                      url: image.url,
                      fit: BoxFit.contain,
                      placeholder: const _GalleryPlaceholder(),
                      loadingPlaceholder: const _GalleryPlaceholder(
                        loading: true,
                      ),
                      errorPlaceholder: const _GalleryPlaceholder(),
                    ),
                  ),
                );
              },
            ),
            if (_controlsVisible && widget.images.length > 1) ...[
              Positioned(
                left: 10,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _GalleryNavButton(
                    icon: Icons.chevron_left_rounded,
                    onTap: _index == 0 ? null : () => _goTo(_index - 1),
                  ),
                ),
              ),
              Positioned(
                right: 10,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _GalleryNavButton(
                    icon: Icons.chevron_right_rounded,
                    onTap: _index == widget.images.length - 1
                        ? null
                        : () => _goTo(_index + 1),
                  ),
                ),
              ),
            ],
            AnimatedOpacity(
              opacity: _controlsVisible ? 1 : 0,
              duration: const Duration(milliseconds: 180),
              child: IgnorePointer(
                ignoring: !_controlsVisible,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _GalleryButton(
                              icon: Icons.arrow_back_rounded,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.56),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${_index + 1} / ${widget.images.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryButton extends StatelessWidget {
  const _GalleryButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.48),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _GalleryNavButton extends StatelessWidget {
  const _GalleryNavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: onTap == null,
      child: AnimatedOpacity(
        opacity: onTap == null ? 0.32 : 1,
        duration: const Duration(milliseconds: 160),
        child: _GalleryButton(icon: icon, onTap: onTap ?? () {}),
      ),
    );
  }
}

class _CreatorAuthorCard extends StatelessWidget {
  const _CreatorAuthorCard({
    super.key,
    required this.author,
    required this.onTap,
  });

  final JmCreatorAuthor author;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = author.background;
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      pressedOpacity: 0.82,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (background.isNotEmpty)
              JmBrowserImage(
                url: background,
                fit: BoxFit.cover,
                placeholder: const _CreatorAuthorPlaceholder(),
                loadingPlaceholder: const _CreatorAuthorPlaceholder(),
                errorPlaceholder: const _CreatorAuthorPlaceholder(),
              )
            else
              const _CreatorAuthorPlaceholder(),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x18000000), Color(0xEA000000)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _CreatorAvatar(url: author.avatar, name: author.name),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          author.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          author.updateDate.isEmpty
                              ? '查看公开作品'
                              : author.updateDate,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white70,
                    size: 20,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreatorAuthorPlaceholder extends StatelessWidget {
  const _CreatorAuthorPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF313137), Color(0xFF17171A)],
        ),
      ),
    );
  }
}

class _CreatorAvatar extends StatelessWidget {
  const _CreatorAvatar({required this.url, required this.name});

  final String url;
  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'J' : name.trim().characters.first;
    final placeholder = ColoredBox(
      color: const Color(0xFF2C2C32),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
    return ClipOval(
      child: SizedBox(
        width: 56,
        height: 56,
        child: url.trim().isEmpty
            ? placeholder
            : JmBrowserImage(
                url: url,
                fit: BoxFit.cover,
                placeholder: placeholder,
                loadingPlaceholder: placeholder,
                errorPlaceholder: placeholder,
              ),
      ),
    );
  }
}

class _CreatorWorkCard extends StatelessWidget {
  const _CreatorWorkCard({super.key, required this.work, required this.onTap});

  final JmCreatorWork work;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = JmCoverImage(url: work.image, title: work.title, radius: 18);
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xE6000000)],
                  stops: [0.38, 1],
                ),
              ),
            ),
            if (work.platformName.isNotEmpty)
              Positioned(
                top: 8,
                left: 8,
                child: JmGlassChip(text: work.platformName.toUpperCase()),
              ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    work.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    work.date.isEmpty ? work.authorName : work.date,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white60, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreatorProfileHeader extends StatelessWidget {
  const _CreatorProfileHeader({
    required this.profile,
    required this.fallbackName,
    required this.fallbackAvatar,
  });

  final JmCreatorProfile? profile;
  final String fallbackName;
  final String fallbackAvatar;

  @override
  Widget build(BuildContext context) {
    final name = profile?.authorName.isNotEmpty == true
        ? profile!.authorName
        : fallbackName.isEmpty
        ? '作者主页'
        : fallbackName;
    final avatar = profile?.avatar.isNotEmpty == true
        ? profile!.avatar
        : fallbackAvatar;
    final background = profile?.background ?? '';
    final date = profile?.workDate ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 196,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (background.isNotEmpty)
              JmBrowserImage(
                url: background,
                fit: BoxFit.cover,
                placeholder: const _CreatorAuthorPlaceholder(),
                loadingPlaceholder: const _CreatorAuthorPlaceholder(),
                errorPlaceholder: const _CreatorAuthorPlaceholder(),
              )
            else
              const _CreatorAuthorPlaceholder(),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x08000000), Color(0xF0000000)],
                ),
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 18,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _CreatorAvatar(url: avatar, name: name),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          date.isEmpty ? '公开创作主页' : '最近更新 · $date',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkHero extends StatelessWidget {
  const _WorkHero({
    required this.detail,
    required this.summary,
    required this.onOpenGallery,
  });

  final JmCreatorWorkDetail? detail;
  final JmCreatorWork? summary;
  final VoidCallback? onOpenGallery;

  @override
  Widget build(BuildContext context) {
    final title = _firstNonEmpty([
      detail?.name ?? '',
      summary?.title ?? '',
      '创作作品',
    ]);
    final author = _firstNonEmpty([
      detail?.authorName ?? '',
      summary?.authorName ?? '',
    ]);
    final date = _firstNonEmpty([detail?.workDate ?? '', summary?.date ?? '']);
    return JmPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: context.jmOnSurface,
                    fontSize: 23,
                    height: 1.18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
              if (onOpenGallery != null)
                FilledButton.icon(
                  onPressed: onOpenGallery,
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: const Text('浏览'),
                ),
            ],
          ),
          if (author.isNotEmpty || date.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 5,
              children: [
                if (author.isNotEmpty) _MetaText(text: author),
                if (date.isNotEmpty) _MetaText(text: date),
                if (detail != null && detail!.images.isNotEmpty)
                  _MetaText(text: '${detail!.images.length} 张图片'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 4, color: context.jmMuted),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: context.jmMuted, fontSize: 11)),
      ],
    );
  }
}

class _WorkImageStrip extends StatelessWidget {
  const _WorkImageStrip({required this.images, required this.onTap});

  final List<JmCreatorImage> images;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final image = images[index];
          return SizedBox(
            width: 110,
            child: JmPressable(
              onTap: () => onTap(index),
              borderRadius: BorderRadius.circular(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: JmBrowserImage(
                  url: image.url,
                  fit: BoxFit.cover,
                  placeholder: _GalleryPlaceholder(label: '${image.page}'),
                  loadingPlaceholder: const _GalleryPlaceholder(loading: true),
                  errorPlaceholder: _GalleryPlaceholder(label: '${image.page}'),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RelatedWorkGrid extends StatelessWidget {
  const _RelatedWorkGrid({required this.works, required this.onTap});

  final List<JmCreatorWork> works;
  final ValueChanged<JmCreatorWork> onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 5
            : constraints.maxWidth >= 560
            ? 4
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: works.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 14,
            crossAxisSpacing: 10,
            childAspectRatio: 0.68,
          ),
          itemBuilder: (context, index) {
            final work = works[index];
            return _CreatorWorkCard(
              key: ValueKey('jm-creator-related-${work.id}'),
              work: work,
              onTap: () => onTap(work),
            );
          },
        );
      },
    );
  }
}

class _GalleryPlaceholder extends StatelessWidget {
  const _GalleryPlaceholder({this.label = 'J', this.loading = false});

  final String label;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF18181B),
      child: Center(
        child: loading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white54,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
      ),
    );
  }
}

class _FilterLabel extends StatelessWidget {
  const _FilterLabel({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label · $value',
      style: TextStyle(
        color: context.jmMuted,
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.total,
    required this.count,
    required this.loading,
    required this.hasMore,
    required this.error,
    required this.onRetry,
  });

  final int total;
  final int count;
  final bool loading;
  final bool hasMore;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: TextButton(
            onPressed: onRetry,
            child: const Text('加载更多失败，点此重试'),
          ),
        ),
      );
    }
    if (!hasMore && count > 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Text(
            total > 0 ? '已经到底了 · 共 $total 个' : '已经到底了',
            style: TextStyle(color: context.jmMuted, fontSize: 10.5),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

List<T> _mergeById<T>(
  List<T> current,
  List<T> incoming,
  String Function(T item) idOf,
) {
  final seen = current.map(idOf).toSet();
  return [...current, ...incoming.where((item) => seen.add(idOf(item)))];
}

String _firstNonEmpty(Iterable<String> values) {
  for (final value in values) {
    if (value.trim().isNotEmpty) return value;
  }
  return '';
}
