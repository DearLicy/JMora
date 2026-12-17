import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/jm_theme.dart';
import 'jm_pressable.dart';
import 'jm_ui.dart';

class JmCommand {
  const JmCommand({
    required this.id,
    required this.label,
    required this.group,
    required this.icon,
    this.subtitle = '',
    this.keywords = const [],
  });

  final String id;
  final String label;
  final String group;
  final IconData icon;
  final String subtitle;
  final List<String> keywords;

  bool matches(String query) {
    final value = query.trim().toLowerCase();
    if (value.isEmpty) return true;
    final haystack = [
      label,
      subtitle,
      group,
      ...keywords,
    ].join(' ').toLowerCase();
    return value.split(RegExp(r'\s+')).every(haystack.contains);
  }
}

Future<String?> showJmCommandPalette(
  BuildContext context, {
  required List<JmCommand> commands,
}) {
  final wide = MediaQuery.sizeOf(context).width >= 700;
  if (!wide) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: 0.82,
          child: _JmCommandPalette(commands: commands, wide: false),
        ),
      ),
    );
  }
  return showDialog<String>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.46),
    builder: (_) => Dialog(
      insetPadding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 620),
        child: _JmCommandPalette(commands: commands, wide: true),
      ),
    ),
  );
}

Future<void> showJmShortcutHelp(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.46),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: JmPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                '桌面快捷键',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 16),
              _ShortcutRow(keys: 'Ctrl / ⌘ + K', label: '打开命令面板'),
              _ShortcutRow(keys: 'Ctrl / ⌘ + 1', label: '首页'),
              _ShortcutRow(keys: 'Ctrl / ⌘ + 2', label: '分类'),
              _ShortcutRow(keys: 'Ctrl / ⌘ + 3', label: '影片'),
              _ShortcutRow(keys: 'Ctrl / ⌘ + 4', label: '我的'),
              _ShortcutRow(keys: 'Ctrl / ⌘ + F', label: '搜索'),
              _ShortcutRow(keys: '?', label: '打开此帮助'),
              _ShortcutRow(keys: 'Esc', label: '关闭浮层'),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.keys, required this.label});

  final String keys;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          SizedBox(
            width: 126,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: context.jmSurfaceMuted,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                keys,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12.5))),
        ],
      ),
    );
  }
}

class _JmCommandPalette extends StatefulWidget {
  const _JmCommandPalette({required this.commands, required this.wide});

  final List<JmCommand> commands;
  final bool wide;

  @override
  State<_JmCommandPalette> createState() => _JmCommandPaletteState();
}

class _JmCommandPaletteState extends State<_JmCommandPalette> {
  final _controller = TextEditingController();
  late final FocusNode _focus = FocusNode(onKeyEvent: _handleKey);
  final _activeCommandKey = GlobalKey();
  final _scrollController = ScrollController();
  int _selected = 0;
  String _query = '';

  List<JmCommand> get _filtered =>
      widget.commands.where((item) => item.matches(_controller.text)).toList();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleQueryChanged);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_handleQueryChanged)
      ..dispose();
    _focus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleQueryChanged() {
    if (_controller.text == _query) return;
    setState(() {
      _query = _controller.text;
      _selected = 0;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _move(int delta) {
    final count = _filtered.length;
    if (count == 0) return;
    setState(() => _selected = (_selected + delta) % count);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selectedContext = _activeCommandKey.currentContext;
      if (mounted && selectedContext != null) {
        Scrollable.ensureVisible(selectedContext, alignment: 0.5);
      }
    });
  }

  void _activate() {
    final items = _filtered;
    if (items.isEmpty) return;
    Navigator.of(context).pop(items[_selected.clamp(0, items.length - 1)].id);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final composing = _controller.value.composing;
    if (composing.isValid && !composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _move(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _move(-1);
      return KeyEventResult.handled;
    }
    // Only navigation arrows should repeat. Activation and dismissal are
    // one-shot commands.
    if (event is KeyRepeatEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _activate();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return JmPanel(
      key: const ValueKey('jm-command-palette'),
      padding: EdgeInsets.zero,
      radius: widget.wide ? 24 : 28,
      child: Column(
        mainAxisSize: widget.wide ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('jm-command-search'),
                    controller: _controller,
                    focusNode: _focus,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _activate(),
                    decoration: InputDecoration(
                      hintText: '搜索页面或操作',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: '清除搜索',
                              onPressed: () {
                                _controller.clear();
                                _focus.requestFocus();
                              },
                              icon: const Icon(Icons.clear_rounded),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  tooltip: '关闭命令面板',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.jmLine),
          Flexible(
            child: items.isEmpty
                ? Semantics(
                    liveRegion: true,
                    child: const Padding(
                      padding: EdgeInsets.all(28),
                      child: Text('没有匹配的页面或操作'),
                    ),
                  )
                : SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (index, command) in items.indexed)
                          Semantics(
                            key: index == _selected
                                ? _activeCommandKey
                                : ValueKey(command.id),
                            selected: index == _selected,
                            button: true,
                            excludeSemantics: true,
                            label: [
                              command.label,
                              if (command.subtitle.isNotEmpty) command.subtitle,
                              command.group,
                            ].join('\n'),
                            onTap: () => Navigator.of(context).pop(command.id),
                            child: JmPressable(
                              key: ValueKey('jm-command-${command.id}'),
                              onTap: () =>
                                  Navigator.of(context).pop(command.id),
                              borderRadius: BorderRadius.circular(14),
                              child: AnimatedContainer(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 160),
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  9,
                                  12,
                                  9,
                                ),
                                margin: const EdgeInsets.only(bottom: 3),
                                decoration: BoxDecoration(
                                  color: index == _selected
                                      ? context.jmSurfaceMuted
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: index == _selected
                                            ? context.jmSurface
                                            : context.jmSurfaceMuted,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        command.icon,
                                        size: 19,
                                        color: index == _selected
                                            ? JmColors.accent
                                            : context.jmMuted,
                                      ),
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            command.label,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if (command.subtitle.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              command.subtitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: context.jmMuted,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Text(
                                      command.group,
                                      style: TextStyle(
                                        color: context.jmSubtle,
                                        fontSize: 9.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
