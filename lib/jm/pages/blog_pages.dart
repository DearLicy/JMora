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

class JmBlogsPage extends StatefulWidget {
  const JmBlogsPage({super.key});

  @override
  State<JmBlogsPage> createState() => _JmBlogsPageState();
}

class _JmBlogsPageState extends State<JmBlogsPage> {
  final _scroll = ScrollController();
  List<JmBlog> _items = const [];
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
      final result = await context.read<JmAppController>().api.getBlogs(
        page: next,
      );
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

  void _open(JmBlog blog) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => JmBlogDetailPage(blog: blog)),
    );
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
            const Text('JM 专栏'),
            Text(
              '公告、杂谈、游戏库与夜宵食堂',
              style: TextStyle(color: muted, fontSize: 10.5),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 1120,
          child: _loading
              ? const JmLoading(label: '正在翻开 JM 专栏')
              : _error != null && _items.isEmpty
              ? JmErrorState(
                  message: _error!,
                  onRetry: () => _load(reset: true),
                )
              : _items.isEmpty
              ? const JmEmptyState(title: '专栏暂时没有内容')
              : JmRefreshIndicator(
                  color: JmColors.accent,
                  onRefresh: () => _load(reset: true),
                  child: ListView.separated(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 44),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _items.length + (_loadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index >= _items.length) {
                        return const Padding(
                          padding: EdgeInsets.all(18),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return _BlogCard(
                        blog: _items[index],
                        onTap: () => _open(_items[index]),
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }
}

class _BlogCard extends StatelessWidget {
  const _BlogCard({required this.blog, required this.onTap});

  final JmBlog blog;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.5);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        hoverScale: 1.006,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (blog.cover.isNotEmpty)
              SizedBox(
                width: 132,
                height: 156,
                child: JmBrowserImage(
                  url: blog.cover,
                  fit: BoxFit.cover,
                  placeholder: const ColoredBox(color: JmColors.surfaceHigh),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (blog.category.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: JmColors.accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              blog.category,
                              style: const TextStyle(
                                color: JmColors.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        const Spacer(),
                        Text(
                          blog.date,
                          style: TextStyle(color: muted, fontSize: 10),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      blog.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        height: 1.28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      blog.excerpt,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: muted,
                        fontSize: 11.5,
                        height: 1.55,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 14,
                          color: muted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            blog.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: muted, fontSize: 10.5),
                          ),
                        ),
                        _Metric(
                          icon: Icons.visibility_outlined,
                          value: blog.views,
                        ),
                        const SizedBox(width: 9),
                        _Metric(
                          icon: Icons.favorite_border_rounded,
                          value: blog.likes,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class JmBlogDetailPage extends StatelessWidget {
  const JmBlogDetailPage({super.key, required this.blog});

  final JmBlog blog;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.5);
    final paragraphs = blog.plainContent
        .split(RegExp(r'\n{2,}'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    return Scaffold(
      appBar: AppBar(title: const Text('JM 专栏')),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 920,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
            children: [
              Text(
                blog.title,
                style: const TextStyle(
                  fontSize: 30,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  ClipOval(
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: blog.avatar.isEmpty
                          ? ColoredBox(
                              color: theme.colorScheme.surfaceContainerHigh,
                              child: const Icon(Icons.person_rounded, size: 18),
                            )
                          : JmBrowserImage(
                              url: blog.avatar,
                              placeholder: ColoredBox(
                                color: theme.colorScheme.surfaceContainerHigh,
                                child: const Icon(
                                  Icons.person_rounded,
                                  size: 18,
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      blog.author,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(blog.date, style: TextStyle(color: muted, fontSize: 11)),
                ],
              ),
              if (blog.cover.isNotEmpty) ...[
                const SizedBox(height: 22),
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: JmBrowserImage(
                      url: blog.cover,
                      fit: BoxFit.cover,
                      placeholder: const ColoredBox(
                        color: JmColors.surfaceHigh,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              for (final paragraph in paragraphs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: SelectableText(
                    paragraph,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.85,
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.86,
                      ),
                    ),
                  ),
                ),
              if (blog.tags.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: blog.tags
                      .where((tag) => tag.isNotEmpty)
                      .map((tag) => JmTagChip(text: tag))
                      .toList(growable: false),
                ),
              ],
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    _Metric(icon: Icons.visibility_outlined, value: blog.views),
                    const SizedBox(width: 18),
                    _Metric(
                      icon: Icons.chat_bubble_outline_rounded,
                      value: blog.comments,
                    ),
                    const SizedBox(width: 18),
                    _Metric(
                      icon: Icons.favorite_border_rounded,
                      value: blog.likes,
                    ),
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

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.value});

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
        Icon(icon, size: 13, color: muted),
        const SizedBox(width: 3),
        Text('$value', style: TextStyle(color: muted, fontSize: 10.5)),
      ],
    );
  }
}
