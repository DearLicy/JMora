import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';
import 'login_sheet.dart';
import '../widgets/jm_refresh_indicator.dart';

class JmForumPage extends StatefulWidget {
  const JmForumPage({super.key});

  @override
  State<JmForumPage> createState() => _JmForumPageState();
}

class _JmForumPageState extends State<JmForumPage> {
  final _scroll = ScrollController();
  List<JmForumPost> _items = const [];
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
      final result = await context.read<JmAppController>().api.getForum(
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('JM 讨论区'),
            Text(
              '作品讨论、情报与站内话题',
              style: TextStyle(color: muted, fontSize: 10.5),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 980,
          child: _loading
              ? const JmLoading(label: '正在读取讨论区')
              : _error != null && _items.isEmpty
              ? JmErrorState(
                  message: _error!,
                  onRetry: () => _load(reset: true),
                )
              : _items.isEmpty
              ? const JmEmptyState(title: '讨论区暂时没有内容')
              : JmRefreshIndicator(
                  color: JmColors.accent,
                  onRefresh: () => _load(reset: true),
                  child: ListView.separated(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 44),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _items.length + (_loadingMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index >= _items.length) {
                        return const Padding(
                          padding: EdgeInsets.all(18),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return _ForumCard(
                        key: ValueKey('jm-forum-card-${_items[index].id}'),
                        post: _items[index],
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }
}

class _ForumCard extends StatefulWidget {
  const _ForumCard({
    super.key,
    required this.post,
    this.onReply,
    this.onDelete,
    this.onDeleteReply,
  });

  final JmForumPost post;
  final ValueChanged<JmForumPost>? onReply;
  final VoidCallback? onDelete;
  final ValueChanged<JmForumReply>? onDeleteReply;

  @override
  State<_ForumCard> createState() => _ForumCardState();
}

class _ForumCardState extends State<_ForumCard> {
  bool _revealed = false;
  bool _showReplies = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.46);
    final post = widget.post;
    final hidden = post.spoiler && !_revealed;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: JmColors.accent.withValues(alpha: 0.12),
                  child: const Icon(
                    Icons.person_rounded,
                    size: 18,
                    color: JmColors.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.author,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (post.levelName.isNotEmpty)
                        Text(
                          post.levelName,
                          style: TextStyle(color: muted, fontSize: 9.5),
                        ),
                    ],
                  ),
                ),
                if (post.spoiler)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: JmColors.gold.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      '剧透',
                      style: TextStyle(
                        color: JmColors.gold,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                Text(post.date, style: TextStyle(color: muted, fontSize: 9.5)),
              ],
            ),
            const SizedBox(height: 11),
            if (hidden)
              JmPressable(
                onTap: () => setState(() => _revealed = true),
                borderRadius: BorderRadius.circular(13),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: context.jmSurfaceMuted,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.visibility_outlined, size: 16, color: muted),
                      const SizedBox(width: 6),
                      Text(
                        '包含剧透，点按查看',
                        style: TextStyle(color: muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              )
            else
              SelectableText(
                post.plainContent,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.65,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.86),
                ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (widget.onDelete != null && _isOwned(context, post))
                  IconButton(
                    key: ValueKey('jm-comment-delete-${post.id}'),
                    tooltip: '删除评论',
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onDelete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 17,
                      color: JmColors.accentSoft,
                    ),
                  ),
                if (widget.onReply != null)
                  TextButton.icon(
                    key: ValueKey('jm-comment-reply-${post.id}'),
                    onPressed: () => widget.onReply!(post),
                    icon: const Icon(Icons.reply_rounded, size: 16),
                    label: const Text('回复'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 30),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.compact,
                      foregroundColor: muted,
                      textStyle: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(Icons.thumb_up_alt_outlined, size: 14, color: muted),
                const SizedBox(width: 4),
                Text(
                  '${post.likes}',
                  style: TextStyle(color: muted, fontSize: 10),
                ),
              ],
            ),
            if (post.replies.isNotEmpty) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: ValueKey('jm-comment-replies-${post.id}'),
                  onPressed: () => setState(() => _showReplies = !_showReplies),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    minimumSize: const Size(0, 28),
                    visualDensity: VisualDensity.compact,
                    foregroundColor: JmColors.accent,
                    textStyle: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(
                    _showReplies ? '收起回复' : '查看 ${post.replies.length} 条回复',
                  ),
                ),
              ),
              if (_showReplies)
                for (final reply in post.replies)
                  _ForumReplyTile(
                    reply: reply,
                    onDelete: widget.onDeleteReply == null
                        ? null
                        : () => widget.onDeleteReply!(reply),
                  ),
            ],
          ],
        ),
      ),
    );
  }

  bool _isOwned(BuildContext context, JmForumPost post) {
    final user = context.read<JmAppController>().user;
    return post.uid.isNotEmpty && user?.uid == post.uid;
  }
}

class _ForumReplyTile extends StatelessWidget {
  const _ForumReplyTile({required this.reply, this.onDelete});

  final JmForumReply reply;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final muted = context.jmMuted;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
      decoration: BoxDecoration(
        color: context.jmSurfaceMuted,
        borderRadius: BorderRadius.circular(13),
        border: Border(
          left: BorderSide(
            color: JmColors.accent.withValues(alpha: 0.5),
            width: 2,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 11,
                backgroundColor: JmColors.accent.withValues(alpha: 0.1),
                child: const Icon(
                  Icons.person_outline_rounded,
                  size: 12,
                  color: JmColors.accent,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  reply.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(reply.date, style: TextStyle(color: muted, fontSize: 9)),
              if (onDelete != null && _isOwned(context))
                IconButton(
                  key: ValueKey('jm-comment-delete-${reply.id}'),
                  tooltip: '删除回复',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: JmColors.accentSoft,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            reply.plainContent,
            style: TextStyle(
              color: context.jmOnSurface.withValues(alpha: 0.82),
              fontSize: 12,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }

  bool _isOwned(BuildContext context) {
    final user = context.read<JmAppController>().user;
    return reply.uid.isNotEmpty && user?.uid == reply.uid;
  }
}

Future<void> showJmCommentsSheet(
  BuildContext context, {
  required String albumId,
  String novelId = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.82,
      child: KeyedSubtree(
        key: const ValueKey('jm-comments-sheet'),
        child: _JmCommentsSheet(albumId: albumId, novelId: novelId),
      ),
    ),
  );
}

class _JmCommentsSheet extends StatefulWidget {
  const _JmCommentsSheet({required this.albumId, required this.novelId});

  final String albumId;
  final String novelId;

  @override
  State<_JmCommentsSheet> createState() => _JmCommentsSheetState();
}

class _JmCommentsSheetState extends State<_JmCommentsSheet> {
  final _scroll = ScrollController();
  final _input = TextEditingController();
  final _inputFocus = FocusNode();
  List<JmForumPost> _items = const [];
  int _page = 0;
  int _total = 0;
  int _epoch = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  bool _sending = false;
  JmForumPost? _replyTarget;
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
    _input.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients || _scroll.position.extentAfter > 420) return;
    unawaited(_load());
  }

  Future<void> _load({bool reset = false, bool manual = false}) async {
    if (!reset &&
        (_loading ||
            _loadingMore ||
            !_hasMore ||
            (!manual && _loadMoreError != null))) {
      return;
    }
    if (reset) _epoch++;
    final epoch = _epoch;
    final next = reset ? 1 : _page + 1;
    if (!reset && _total > 0 && _items.length >= _total) return;
    setState(() {
      if (reset) {
        _loading = true;
        _loadingMore = false;
        _error = null;
        _loadMoreError = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final page = await context.read<JmAppController>().api.getForum(
        page: next,
        mode: widget.novelId.isNotEmpty ? 'novel' : 'comic',
        comicId: widget.albumId,
        novelId: widget.novelId,
      );
      if (!mounted || epoch != _epoch) return;
      final incoming = page.items.where(
        (item) => reset || !_items.any((old) => old.id == item.id),
      );
      final merged = reset
          ? incoming.toList(growable: false)
          : [..._items, ...incoming];
      setState(() {
        _items = merged;
        _page = next;
        _total = page.total;
        _hasMore =
            page.items.isNotEmpty &&
            (page.total <= 0 || merged.length < page.total);
        _loading = false;
        _loadingMore = false;
        _loadMoreError = null;
      });
    } catch (error) {
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (reset) {
          _error = error.toString();
        } else {
          _loadMoreError = error.toString();
        }
      });
    }
  }

  Future<void> _send() async {
    final content = _input.text.trim();
    if (content.isEmpty || _sending) return;
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      final loggedIn = await showJmLoginSheet(context);
      if (!mounted || !loggedIn) return;
    }
    setState(() => _sending = true);
    try {
      final message = await controller.api.postComment(
        content: content,
        albumId: widget.albumId,
        novelId: widget.novelId,
        replyTo: _replyTarget?.id ?? '',
      );
      if (!mounted) return;
      _input.clear();
      setState(() => _replyTarget = null);
      showJmMessage(context, message);
      await _load(reset: true);
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _beginReply(JmForumPost post) {
    setState(() => _replyTarget = post);
    _inputFocus.requestFocus();
  }

  Future<void> _deleteComment(String commentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除评论？'),
        content: const Text('删除后无法恢复。评论内容以官方服务器处理结果为准。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const ValueKey('jm-comment-delete-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: JmColors.accent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final result = await context.read<JmAppController>().api.deleteComment(
        commentId: commentId,
        albumId: widget.albumId,
        novelId: widget.novelId,
      );
      if (!mounted) return;
      if (!result.success) {
        showJmMessage(context, result.message, error: true);
        return;
      }
      showJmMessage(context, result.message.isEmpty ? '评论已删除' : result.message);
      await _load(reset: true);
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.48);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 14, 10),
          child: Row(
            children: [
              const Text(
                '评论与讨论',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
              ),
              const SizedBox(width: 8),
              if (!_loading)
                Text(
                  '$_total 条',
                  style: TextStyle(color: muted, fontSize: 10.5),
                ),
              const Spacer(),
              IconButton(
                onPressed: _loading ? null : () => _load(reset: true),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const JmLoading(label: '正在读取评论')
              : _error != null
              ? JmErrorState(
                  message: _error!,
                  onRetry: () => _load(reset: true),
                )
              : _items.isEmpty
              ? const JmEmptyState(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: '还没有评论',
                  message: '成为第一个留下想法的人。',
                )
              : ListView.separated(
                  key: const ValueKey('jm-comment-list'),
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                  itemCount: _items.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    if (index < _items.length) {
                      final post = _items[index];
                      return _ForumCard(
                        key: ValueKey('jm-comment-card-${post.id}'),
                        post: post,
                        onReply: _beginReply,
                        onDelete: () => unawaited(_deleteComment(post.id)),
                        onDeleteReply: (reply) =>
                            unawaited(_deleteComment(reply.id)),
                      );
                    }
                    return _CommentListFooter(
                      loading: _loadingMore,
                      error: _loadMoreError,
                      hasMore: _hasMore,
                      onLoadMore: () => unawaited(_load(manual: true)),
                    );
                  },
                ),
        ),
        if (!_loading && _error == null)
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.55),
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_replyTarget != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Container(
                        key: const ValueKey('jm-comment-reply-target'),
                        padding: const EdgeInsets.fromLTRB(10, 5, 5, 5),
                        decoration: BoxDecoration(
                          color: context.jmSurfaceMuted,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.reply_rounded,
                              size: 15,
                              color: JmColors.accent,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '正在回复 @${_replyTarget!.author}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              key: const ValueKey('jm-comment-reply-cancel'),
                              tooltip: '取消回复',
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  setState(() => _replyTarget = null),
                              icon: const Icon(Icons.close_rounded, size: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('jm-comment-input'),
                          controller: _input,
                          focusNode: _inputFocus,
                          minLines: 1,
                          maxLines: 3,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: _replyTarget == null
                                ? '写下你的评论…'
                                : '回复 @${_replyTarget!.author}…',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      IconButton.filled(
                        key: const ValueKey('jm-comment-send'),
                        onPressed: _sending ? null : _send,
                        icon: _sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 19),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _CommentListFooter extends StatelessWidget {
  const _CommentListFooter({
    required this.loading,
    required this.error,
    required this.hasMore,
    required this.onLoadMore,
  });

  final bool loading;
  final String? error;
  final bool hasMore;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(
          child: SizedBox(
            width: 21,
            height: 21,
            child: CircularProgressIndicator(strokeWidth: 2.1),
          ),
        ),
      );
    }
    if (error != null) {
      return Center(
        child: TextButton(
          onPressed: onLoadMore,
          child: const Text('加载失败，点此重试'),
        ),
      );
    }
    if (hasMore) {
      return Center(
        child: TextButton(onPressed: onLoadMore, child: const Text('加载更多评论')),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        '已经到底了',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
          fontSize: 10,
        ),
      ),
    );
  }
}
