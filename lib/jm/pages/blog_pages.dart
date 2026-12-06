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
import 'blog_reader_page.dart';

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
  String? _loadMoreError;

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
    if (_loadingMore || _loadMoreError != null) return;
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
        _loading = _items.isEmpty;
        _error = null;
        _loadMoreError = null;
      } else {
        _loadingMore = true;
        _loadMoreError = null;
      }
    });
    try {
      final result = await context.read<JmAppController>().api.getBlogs(
        page: next,
      );
      if (!mounted) return;
      setState(() {
        final added = reset
            ? result.items
            : result.items
                  .where((item) => !_items.any((old) => old.id == item.id))
                  .toList(growable: false);
        _items = reset ? result.items : [..._items, ...added];
        _page = next;
        _total = !reset && result.items.isEmpty ? _items.length : result.total;
        _loading = false;
        _loadingMore = false;
        _error = null;
        _loadMoreError = null;
      });
    } catch (error) {
      if (!mounted) return;
      if (reset) {
        setState(() {
          _loading = false;
          _error = _items.isEmpty ? error.toString() : null;
          _loadMoreError = _items.isEmpty ? null : error.toString();
        });
        if (_items.isNotEmpty) {
          showJmMessage(context, '刷新失败：${error.toString()}', error: true);
        }
      } else {
        setState(() {
          _loading = false;
          _loadingMore = false;
          _loadMoreError = error.toString();
        });
      }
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
                    itemCount:
                        _items.length +
                        (_loadingMore || _loadMoreError != null ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index >= _items.length) {
                        return _BlogListFooter(
                          loading: _loadingMore,
                          error: _loadMoreError,
                          onRetry: () {
                            setState(() => _loadMoreError = null);
                            unawaited(_load());
                          },
                        );
                      }
                      return _BlogCard(
                        key: ValueKey('jm-blog-card-${_items[index].id}'),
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
  const _BlogCard({super.key, required this.blog, required this.onTap});

  final JmBlog blog;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.5);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: JmPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 430 || textScale > 1.2;
            final cover = blog.cover.isEmpty
                ? null
                : JmBrowserImage(
                    url: blog.cover,
                    fit: BoxFit.cover,
                    placeholder: ColoredBox(
                      color: theme.colorScheme.surfaceContainerHigh,
                    ),
                  );
            final details = _details(context, muted, stacked: stacked);
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (cover != null)
                    AspectRatio(aspectRatio: 16 / 8.8, child: cover),
                  details,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (cover != null)
                  SizedBox(width: 138, height: 158, child: cover),
                Expanded(child: details),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _details(BuildContext context, Color muted, {required bool stacked}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
      child: Column(
        mainAxisSize: stacked ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (blog.category.isNotEmpty)
                Flexible(
                  child: Container(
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: JmColors.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              if (blog.date.isNotEmpty)
                Text(blog.date, style: TextStyle(color: muted, fontSize: 10)),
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
            style: TextStyle(color: muted, fontSize: 11.5, height: 1.55),
          ),
          if (stacked) const SizedBox(height: 13) else const Spacer(),
          Wrap(
            spacing: 14,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Metric(icon: Icons.person_outline_rounded, label: blog.author),
              _Metric(icon: Icons.visibility_outlined, value: blog.views),
              _Metric(icon: Icons.favorite_border_rounded, value: blog.likes),
            ],
          ),
        ],
      ),
    );
  }
}

class _BlogListFooter extends StatelessWidget {
  const _BlogListFooter({
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(18),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      );
    }
    return JmPressable(
      key: const ValueKey('jm-blog-load-more-retry'),
      onTap: onRetry,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            const Icon(Icons.refresh_rounded, color: JmColors.accent, size: 20),
            const SizedBox(height: 5),
            Text(
              error == null ? '继续加载' : '加载失败，点此重试',
              style: TextStyle(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.68),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, this.value, this.label});

  final IconData icon;
  final int? value;
  final String? label;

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
        Flexible(
          child: Text(
            label ?? '${value ?? 0}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: muted, fontSize: 10.5),
          ),
        ),
      ],
    );
  }
}
