import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../models/jm_models.dart';
import '../widgets/jm_scrambled_image.dart';
import '../widgets/jm_widgets.dart';

class JmReaderPage extends StatefulWidget {
  const JmReaderPage({
    super.key,
    required this.readId,
    required this.albumId,
    required this.title,
    this.initialPage = 1,
  });

  final String readId;
  final String albumId;
  final String title;
  final int initialPage;

  @override
  State<JmReaderPage> createState() => _JmReaderPageState();
}

class _JmReaderPageState extends State<JmReaderPage> {
  JmReadData? _read;
  String? _error;
  bool _loading = true;
  bool _horizontal = false;
  late int _page = widget.initialPage < 1 ? 1 : widget.initialPage;
  final _scroll = ScrollController();
  late final _pages = PageController(initialPage: _page - 1);

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pages.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final read = await context.read<JmAppController>().api.getRead(
        widget.readId,
      );
      if (!mounted) return;
      setState(() {
        _read = read;
        if (_page > read.images.length) {
          _page = read.images.isEmpty ? 1 : read.images.length;
        }
        _loading = false;
      });
      unawaited(_rememberPage(_page));
      unawaited(_recordHistory());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final read = _read;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.78),
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            if (read != null)
              Text(
                '${_page == 0 ? 1 : _page} / ${read.images.length}',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _horizontal ? '纵向阅读' : '翻页阅读',
            onPressed: () => setState(() => _horizontal = !_horizontal),
            icon: Icon(
              _horizontal ? Icons.view_agenda_rounded : Icons.looks_two_rounded,
            ),
          ),
          IconButton(
            tooltip: '刷新',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const JmLoading(label: '正在取回画页')
          : _error != null
          ? JmErrorState(message: _error!, onRetry: _load)
          : read == null
          ? const JmEmptyState(title: '没有可阅读的画页')
          : _horizontal
          ? PageView.builder(
              controller: _pages,
              itemCount: read.images.length,
              onPageChanged: (index) {
                setState(() => _page = index + 1);
                unawaited(_rememberPage(_page));
              },
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                    child: JmScrambledImage(
                      url: read.images[index].url,
                      aid: read.id,
                      scrambleId: read.scrambleId,
                    ),
                  ),
                );
              },
            )
          : ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.only(bottom: 34),
              itemCount: read.images.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: JmScrambledImage(
                    url: read.images[index].url,
                    aid: read.id,
                    scrambleId: read.scrambleId,
                  ),
                );
              },
            ),
    );
  }

  Future<void> _recordHistory() async {
    try {
      await context.read<JmAppController>().api.recordHistory(widget.albumId);
    } catch (_) {}
  }

  Future<void> _rememberPage(int page) async {
    await context.read<JmAppController>().saveReadingPosition(
      albumId: widget.albumId,
      readId: widget.readId,
      chapterTitle: widget.title,
      page: page,
    );
  }
}
