import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_browser_image.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmNovelsPage extends StatefulWidget {
  const JmNovelsPage({super.key, this.filter = ''});

  final String filter;

  @override
  State<JmNovelsPage> createState() => _JmNovelsPageState();
}

class _JmNovelsPageState extends State<JmNovelsPage> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  List<JmNovelSummary> _items = const [];
  String _query = '';
  int _page = 0;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 520) {
      unawaited(_load());
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loadingMore) return;
    final next = reset ? 1 : _page + 1;
    if (!reset && _total > 0 && _items.length >= _total) return;
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final api = context.read<JmAppController>().api;
      final result = _query.isEmpty
          ? await api.getNovels(page: next, filter: widget.filter)
          : await api.searchNovels(_query, page: next);
      if (!mounted) return;
      setState(() {
        _items = reset
            ? result.items
            : [
                ..._items,
                ...result.items.where(
                  (item) => !_items.any((old) => old.id == item.id),
                ),
              ];
        _page = next;
        _total = result.total;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = error.toString();
      });
    }
  }

  void _open(JmNovelSummary novel) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => JmNovelDetailPage(novel: novel)),
    );
  }

  Future<void> _submitSearch() async {
    final query = _search.text.trim();
    if (query == _query) return;
    setState(() {
      _query = query;
      _items = const [];
      _page = 0;
      _total = 0;
    });
    await _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.filter.isEmpty ? 'JM 小说' : '作者：${widget.filter}'),
            Text('漫画之外的另一条阅读线', style: TextStyle(color: muted, fontSize: 10.5)),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1360,
          child: _loading
              ? const JmLoading(label: '正在整理小说书架')
              : _error != null && _items.isEmpty
              ? JmErrorState(
                  message: _error!,
                  onRetry: () => _load(reset: true),
                )
              : _items.isEmpty
              ? const JmEmptyState(title: '小说区暂时没有内容')
              : JmRefreshIndicator(
                  color: JmColors.accent,
                  onRefresh: () => _load(reset: true),
                  child: CustomScrollView(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                          child: TextField(
                            controller: _search,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _submitSearch(),
                            decoration: InputDecoration(
                              hintText: widget.filter.isEmpty
                                  ? '搜索小说名或作者'
                                  : '在 ${widget.filter} 的作品中搜索',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: IconButton(
                                onPressed: _submitSearch,
                                icon: const Icon(Icons.arrow_forward_rounded),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
                          child: JmSectionHeader(
                            title: _query.isEmpty ? '连载与短篇' : '搜索结果',
                            subtitle: '共 $_total 部 · 章节权限由官方账号决定',
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 190,
                                mainAxisSpacing: 15,
                                crossAxisSpacing: 15,
                                childAspectRatio: 0.58,
                              ),
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final novel = _items[index];
                            return _NovelCard(
                              novel: novel,
                              onTap: () => _open(novel),
                            );
                          }, childCount: _items.length),
                        ),
                      ),
                      if (_loadingMore)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 30),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _NovelCard extends StatelessWidget {
  const _NovelCard({required this.novel, required this.onTap});

  final JmNovelSummary novel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.46);
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      hoverScale: 1.015,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  JmBrowserImage(
                    url: novel.cover,
                    fit: BoxFit.cover,
                    placeholder: ColoredBox(
                      color: theme.colorScheme.surfaceContainerHigh,
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xD9000000)],
                        stops: [0.54, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Text(
                      novel.lastChapterTitle.isEmpty
                          ? '开始阅读'
                          : novel.lastChapterTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 9.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            novel.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            novel.author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class JmNovelDetailPage extends StatefulWidget {
  const JmNovelDetailPage({super.key, required this.novel});

  final JmNovelSummary novel;

  @override
  State<JmNovelDetailPage> createState() => _JmNovelDetailPageState();
}

class _JmNovelDetailPageState extends State<JmNovelDetailPage> {
  JmNovelDetail? _detail;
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
    try {
      final detail = await context.read<JmAppController>().api.getNovel(
        widget.novel.id,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  void _read(int index) {
    final detail = _detail;
    if (detail == null) return;
    final chapter = detail.chapters[index];
    if (chapter.locked) {
      showJmMessage(context, '该章节需要登录或由官方账号购买后阅读', error: true);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            JmNovelReaderPage(novel: detail, initialChapterIndex: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    if (_loading) {
      return const Scaffold(
        body: SafeArea(child: JmLoading(label: '正在打开小说')),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: JmErrorState(message: _error!, onRetry: _load),
      );
    }
    final detail = _detail!;
    final firstChapter = detail.chapters.isEmpty ? -1 : 0;
    return Scaffold(
      appBar: AppBar(title: const Text('小说详情')),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1120,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 46),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: SizedBox(
                      width: 158,
                      height: 214,
                      child: JmBrowserImage(
                        url: detail.cover,
                        fit: BoxFit.cover,
                        placeholder: ColoredBox(
                          color: theme.colorScheme.surfaceContainerHigh,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detail.title,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1.2,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          detail.author,
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            _NovelMeta(
                              icon: Icons.visibility_outlined,
                              text: '${detail.views}',
                            ),
                            _NovelMeta(
                              icon: Icons.favorite_border_rounded,
                              text: '${detail.likes}',
                            ),
                            if (detail.status.isNotEmpty)
                              _NovelMeta(
                                icon: Icons.schedule_rounded,
                                text: detail.status == 'Ongoing'
                                    ? '连载中'
                                    : '已完结',
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: firstChapter < 0 ? null : () => _read(firstChapter),
                icon: const Icon(Icons.auto_stories_rounded),
                label: const Text('开始阅读'),
              ),
              if (detail.plainDescription.isNotEmpty) ...[
                const SizedBox(height: 26),
                const Text(
                  '简介',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  detail.plainDescription,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.75,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
                  ),
                ),
              ],
              if (detail.tags.isNotEmpty) ...[
                const SizedBox(height: 18),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: detail.tags
                      .map((tag) => JmTagChip(text: tag))
                      .toList(growable: false),
                ),
              ],
              const SizedBox(height: 26),
              JmSectionHeader(
                title: '章节',
                subtitle: '共 ${detail.chapters.length} 章 · 权限由官方账号决定',
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: List.generate(detail.chapters.length, (index) {
                    final chapter = detail.chapters[index];
                    return ListTile(
                      dense: true,
                      onTap: () => _read(index),
                      leading: CircleAvatar(
                        radius: 15,
                        backgroundColor: chapter.locked
                            ? theme.colorScheme.surfaceContainerHigh
                            : JmColors.accent.withValues(alpha: 0.12),
                        child: Icon(
                          chapter.locked
                              ? Icons.lock_outline_rounded
                              : Icons.menu_book_rounded,
                          size: 16,
                          color: chapter.locked ? muted : JmColors.accent,
                        ),
                      ),
                      title: Text(
                        chapter.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: chapter.isNew
                          ? const Text(
                              'NEW',
                              style: TextStyle(
                                color: JmColors.accent,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : const Icon(Icons.chevron_right_rounded, size: 18),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NovelMeta extends StatelessWidget {
  const _NovelMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.48);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: muted, size: 13),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(color: muted, fontSize: 10)),
        ],
      ),
    );
  }
}

class JmNovelReaderPage extends StatefulWidget {
  const JmNovelReaderPage({
    super.key,
    required this.novel,
    required this.initialChapterIndex,
  });

  final JmNovelDetail novel;
  final int initialChapterIndex;

  @override
  State<JmNovelReaderPage> createState() => _JmNovelReaderPageState();
}

class _JmNovelReaderPageState extends State<JmNovelReaderPage> {
  late int _index = widget.initialChapterIndex;
  JmNovelChapterContent? _content;
  bool _loading = true;
  String? _error;
  double _fontSize = 17;
  bool _dark = false;

  @override
  void initState() {
    super.initState();
    _dark = context.read<JmThemeController>().isDark;
    _load();
  }

  Future<void> _load() async {
    final chapters = widget.novel.chapters;
    if (chapters.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final content = await context.read<JmAppController>().api.getNovelChapter(
        novelId: widget.novel.id,
        chapterId: chapters[_index].id,
      );
      if (!mounted) return;
      setState(() {
        _content = content;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _switchChapter(int next) async {
    final chapters = widget.novel.chapters;
    if (next < 0 || next >= chapters.length) return;
    if (chapters[next].locked) {
      showJmMessage(context, '该章节需要官方账号权限', error: true);
      return;
    }
    setState(() => _index = next);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final background = _dark
        ? const Color(0xFF101012)
        : const Color(0xFFF7F4EF);
    final foreground = _dark
        ? const Color(0xFFE9E6DF)
        : const Color(0xFF292522);
    final chapter = widget.novel.chapters.isEmpty
        ? null
        : widget.novel.chapters[_index];
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: foreground,
                      size: 19,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          widget.novel.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          chapter?.title ?? '',
                          style: TextStyle(
                            color: foreground.withValues(alpha: 0.45),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _dark = !_dark),
                    icon: Icon(
                      _dark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      color: foreground,
                      size: 19,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _showFontSheet(),
                    icon: Icon(
                      Icons.text_fields_rounded,
                      color: foreground,
                      size: 19,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const JmLoading(label: '正在载入章节')
                  : _error != null
                  ? JmErrorState(message: _error!, onRetry: _load)
                  : _content == null || _content!.plainText.isEmpty
                  ? const JmEmptyState(title: '这一章暂时没有内容')
                  : SelectionArea(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 100),
                        children: [
                          Text(
                            _content!.title,
                            style: TextStyle(
                              color: foreground,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 18),
                          for (final paragraph
                              in _content!.plainText
                                  .split(RegExp(r'\n{2,}'))
                                  .map((item) => item.trim())
                                  .where((item) => item.isNotEmpty))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Text(
                                paragraph,
                                style: TextStyle(
                                  color: foreground.withValues(alpha: 0.88),
                                  fontSize: _fontSize,
                                  height: 1.9,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomSheet: _loading
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
                decoration: BoxDecoration(
                  color: background.withValues(alpha: 0.96),
                  border: Border(
                    top: BorderSide(color: foreground.withValues(alpha: 0.08)),
                  ),
                ),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: _index > 0
                          ? () => _switchChapter(_index - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded, size: 18),
                      label: const Text('上一章'),
                    ),
                    const Spacer(),
                    Text(
                      '${_index + 1} / ${widget.novel.chapters.length}',
                      style: TextStyle(
                        color: foreground.withValues(alpha: 0.45),
                        fontSize: 10.5,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _index + 1 < widget.novel.chapters.length
                          ? () => _switchChapter(_index + 1)
                          : null,
                      label: const Text('下一章'),
                      icon: const Icon(Icons.chevron_right_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _showFontSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '文字大小',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('A', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Slider(
                      value: _fontSize,
                      min: 14,
                      max: 24,
                      divisions: 10,
                      onChanged: (value) {
                        setState(() => _fontSize = value);
                        setSheetState(() {});
                      },
                    ),
                  ),
                  const Text(
                    'A',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
