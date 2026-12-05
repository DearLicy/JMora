import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import 'jm_pressable.dart';
import 'jm_ui.dart';
import 'jm_widgets.dart';

class JmFolderSelection {
  const JmFolderSelection({required this.id, required this.name});

  final String id;
  final String name;
}

Future<void> showJmComicFolderManager(
  BuildContext context, {
  required List<JmFavoriteFolder> folders,
  required VoidCallback onChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        JmComicFolderManagerSheet(folders: folders, onChanged: onChanged),
  );
}

Future<JmFolderSelection?> showJmComicFolderPicker(
  BuildContext context, {
  required List<JmFavoriteFolder> folders,
  String selectedFolderId = '',
}) {
  return showModalBottomSheet<JmFolderSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => JmComicFolderPickerSheet(
      folders: folders,
      selectedFolderId: selectedFolderId,
    ),
  );
}

class JmComicFolderManagerSheet extends StatefulWidget {
  const JmComicFolderManagerSheet({
    super.key,
    required this.folders,
    required this.onChanged,
  });

  final List<JmFavoriteFolder> folders;
  final VoidCallback onChanged;

  @override
  State<JmComicFolderManagerSheet> createState() =>
      _JmComicFolderManagerSheetState();
}

class _JmComicFolderManagerSheetState extends State<JmComicFolderManagerSheet> {
  late List<JmFavoriteFolder> _folders = List.of(widget.folders);
  bool _busy = false;

  Future<String?> _askFolderName(String title, {String initial = ''}) {
    return showDialog<String>(
      context: context,
      builder: (_) => _ComicFolderNameDialog(title: title, initial: initial),
    );
  }

  Future<bool> _confirmDelete(JmFavoriteFolder folder) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('删除漫画收藏夹？'),
            content: Text('将删除「${folder.name}」。收藏内容以官方服务器处理结果为准，此操作无法在客户端撤销。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('取消'),
              ),
              FilledButton(
                key: const ValueKey('jm-comic-folder-delete-confirm'),
                style: FilledButton.styleFrom(
                  backgroundColor: JmColors.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('删除'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _createFolder() async {
    final name = await _askFolderName('新建漫画收藏夹');
    if (!mounted || name == null) return;
    await _mutate(
      type: 'add',
      folderName: name,
      successMessage: '已创建收藏夹「$name」',
    );
  }

  Future<void> _renameFolder(JmFavoriteFolder folder) async {
    final name = await _askFolderName('重命名收藏夹', initial: folder.name);
    if (!mounted || name == null || name == folder.name) return;
    await _mutate(
      type: 'edit',
      folderId: folder.id,
      folderName: name,
      successMessage: '收藏夹已重命名',
    );
  }

  Future<void> _deleteFolder(JmFavoriteFolder folder) async {
    if (!await _confirmDelete(folder) || !mounted) return;
    await _mutate(
      type: 'del',
      folderId: folder.id,
      folderName: folder.name,
      successMessage: '收藏夹已删除',
    );
  }

  Future<void> _mutate({
    required String type,
    required String folderName,
    required String successMessage,
    String folderId = '',
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final api = context.read<JmAppController>().api;
      final result = await api.editFavoriteFolder(
        type: type,
        folderId: folderId,
        folderName: folderName,
      );
      if (!result.success) {
        if (mounted) showJmMessage(context, result.message, error: true);
        return;
      }
      try {
        final folders = await api.getFavoriteFolders();
        if (!mounted) return;
        setState(() => _folders = folders);
        widget.onChanged();
        showJmMessage(context, successMessage);
      } catch (_) {
        if (!mounted) return;
        widget.onChanged();
        showJmMessage(context, '操作已提交，但收藏夹列表刷新失败，请重新打开', error: true);
      }
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.jmMuted;
    return JmContentFrame(
      maxWidth: 680,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: JmPanel(
            key: const ValueKey('jm-comic-folder-manager'),
            padding: EdgeInsets.zero,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 700),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 15, 10, 11),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '管理漫画收藏夹',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '关闭',
                          onPressed: _busy
                              ? null
                              : () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const ValueKey('jm-comic-folder-add'),
                        onPressed: _busy ? null : _createFolder,
                        icon: const Icon(Icons.create_new_folder_outlined),
                        label: const Text('新建收藏夹'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _folders.isEmpty
                        ? const JmEmptyState(
                            icon: Icons.folder_off_outlined,
                            title: '还没有自定义收藏夹',
                            message: '新建收藏夹后，可把漫画按主题归档。',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                            itemCount: _folders.length,
                            separatorBuilder: (_, _) =>
                                const JmDivider(indent: 52),
                            itemBuilder: (context, index) {
                              final folder = _folders[index];
                              return ListTile(
                                key: ValueKey(
                                  'jm-comic-folder-row-${folder.id}',
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                leading: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: context.jmSurfaceMuted,
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: const Icon(
                                    Icons.folder_rounded,
                                    color: JmColors.accent,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  folder.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${jmCount(folder.count)} 部漫画',
                                  style: TextStyle(
                                    color: muted,
                                    fontSize: 10.5,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      key: ValueKey(
                                        'jm-comic-folder-rename-${folder.id}',
                                      ),
                                      tooltip: '重命名',
                                      onPressed: _busy
                                          ? null
                                          : () => _renameFolder(folder),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 19,
                                      ),
                                    ),
                                    IconButton(
                                      key: ValueKey(
                                        'jm-comic-folder-delete-${folder.id}',
                                      ),
                                      tooltip: '删除',
                                      onPressed: _busy
                                          ? null
                                          : () => _deleteFolder(folder),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 19,
                                        color: JmColors.accentSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class JmComicFolderPickerSheet extends StatelessWidget {
  const JmComicFolderPickerSheet({
    super.key,
    required this.folders,
    this.selectedFolderId = '',
  });

  final List<JmFavoriteFolder> folders;
  final String selectedFolderId;

  @override
  Widget build(BuildContext context) {
    return JmContentFrame(
      maxWidth: 680,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: JmPanel(
            key: const ValueKey('jm-comic-folder-picker'),
            padding: EdgeInsets.zero,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 640),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 15, 10, 11),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '移动到收藏夹',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '关闭',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: folders.isEmpty
                        ? const JmEmptyState(
                            icon: Icons.folder_off_outlined,
                            title: '还没有自定义收藏夹',
                            message: '请先在“我的”里创建收藏夹，再移动漫画。',
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                            children: [
                              for (final folder in folders) ...[
                                const SizedBox(height: 4),
                                _FolderChoice(
                                  key: ValueKey(
                                    'jm-comic-folder-choice-${folder.id}',
                                  ),
                                  id: folder.id,
                                  name: folder.name,
                                  count: folder.count,
                                  selected: selectedFolderId == folder.id,
                                  onTap: () => Navigator.of(context).pop(
                                    JmFolderSelection(
                                      id: folder.id,
                                      name: folder.name,
                                    ),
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
    );
  }
}

class _FolderChoice extends StatelessWidget {
  const _FolderChoice({
    super.key,
    required this.id,
    required this.name,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final String name;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JmPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? context.jmSurfaceMuted : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.folder_rounded : Icons.folder_outlined,
              color: selected ? JmColors.accent : context.jmMuted,
              size: 21,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (count > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${jmCount(count)} 部漫画',
                      style: TextStyle(color: context.jmMuted, fontSize: 10.5),
                    ),
                  ],
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                color: JmColors.accent,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _ComicFolderNameDialog extends StatefulWidget {
  const _ComicFolderNameDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<_ComicFolderNameDialog> createState() => _ComicFolderNameDialogState();
}

class _ComicFolderNameDialogState extends State<_ComicFolderNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = '请输入收藏夹名称');
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey('jm-comic-folder-name-input'),
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: '收藏夹名称',
          hintText: '例如：剧情收藏',
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const ValueKey('jm-comic-folder-name-confirm'),
          onPressed: _submit,
          child: const Text('确认'),
        ),
      ],
    );
  }
}
