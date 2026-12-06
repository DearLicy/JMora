import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/jm_api.dart';
import '../auth/jm_app_controller.dart';
import '../models/jm_extended_models.dart';
import '../models/jm_models.dart';
import '../widgets/jm_widgets.dart';
import 'blog_reader_page.dart';
import 'novel_reader_page.dart';
import 'reader_page.dart';

Future<void> openJmReadingHistoryEntry(
  BuildContext context,
  JmReadingPosition item,
) async {
  final route = switch (item.kind) {
    JmReadingKind.comic => MaterialPageRoute<void>(
      builder: (_) => JmReaderPage(
        readId: item.readId,
        albumId: item.albumId,
        title: item.chapterTitle.isEmpty
            ? item.displayTitle
            : item.chapterTitle,
        albumTitle: item.albumTitle,
        coverUrl: item.coverUrl,
        initialPage: item.page,
      ),
    ),
    JmReadingKind.novel => MaterialPageRoute<void>(
      builder: (_) => _JmNovelHistoryResumePage(item: item),
    ),
    JmReadingKind.article => MaterialPageRoute<void>(
      builder: (_) => JmBlogDetailPage(
        blog: JmBlog(
          id: item.albumId,
          title: item.displayTitle,
          author: '',
          avatar: '',
          cover: item.coverUrl,
          category: '',
          tags: const [],
          contentHtml: '',
          date: '',
          views: 0,
          comments: 0,
          likes: 0,
        ),
      ),
    ),
  };
  await Navigator.of(context).push(route);
}

class _JmNovelHistoryResumePage extends StatefulWidget {
  const _JmNovelHistoryResumePage({required this.item});

  final JmReadingPosition item;

  @override
  State<_JmNovelHistoryResumePage> createState() =>
      _JmNovelHistoryResumePageState();
}

class _JmNovelHistoryResumePageState extends State<_JmNovelHistoryResumePage> {
  JmNovelDetail? _novel;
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
      final novel = await context.read<JmAppController>().api.getNovel(
        widget.item.albumId,
      );
      if (!mounted) return;
      if (novel.chapters.isEmpty) {
        throw const JmApiException('这本小说暂时没有可读章节');
      }
      setState(() {
        _novel = novel;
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

  int _initialChapterIndex(JmNovelDetail novel) {
    final savedIndex = novel.chapters.indexWhere(
      (chapter) => chapter.id == widget.item.readId && !chapter.locked,
    );
    if (savedIndex >= 0) return savedIndex;
    final fallback = novel.chapters.indexWhere((chapter) => !chapter.locked);
    if (fallback >= 0) return fallback;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final novel = _novel;
    if (novel != null) {
      return JmNovelReaderPage(
        novel: novel,
        initialChapterIndex: _initialChapterIndex(novel),
        resumeSavedPosition: true,
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.item.displayTitle)),
      body: SafeArea(
        top: false,
        child: _loading
            ? const JmLoading(label: '正在恢复小说阅读进度')
            : JmErrorState(message: _error!, onRetry: _load),
      ),
    );
  }
}
