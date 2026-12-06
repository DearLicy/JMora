import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../layout/jm_layout.dart';
import '../models/jm_extended_models.dart';
import '../theme/jm_theme.dart';
import '../widgets/jm_ui.dart';
import '../widgets/jm_widgets.dart';
import 'login_sheet.dart';

class JmTagBlockPage extends StatefulWidget {
  const JmTagBlockPage({super.key});

  @override
  State<JmTagBlockPage> createState() => _JmTagBlockPageState();
}

class _JmTagBlockPageState extends State<JmTagBlockPage> {
  JmTagBlockSetting? _setting;
  Set<String> _selected = {};
  Set<String> _initial = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final controller = context.read<JmAppController>();
    if (!controller.isLoggedIn) {
      if (mounted) {
        setState(() {
          _loading = false;
          _setting = null;
          _error = null;
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final setting = await controller.api.getTagBlockSetting();
      if (!mounted) return;
      final blocked = setting.tagList
          .where((item) => item.blocked)
          .map((item) => item.tag)
          .toSet();
      setState(() {
        _setting = setting;
        _selected = blocked;
        _initial = {...blocked};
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

  Future<void> _login() async {
    await showJmLoginSheet(context);
    if (!mounted) return;
    await _load();
  }

  void _toggle(String tag) {
    final setting = _setting;
    if (setting == null || !setting.canEdit || _saving) return;
    setState(() {
      if (_selected.contains(tag)) {
        _selected.remove(tag);
      } else {
        _selected.add(tag);
      }
    });
  }

  Future<void> _save() async {
    final setting = _setting;
    if (setting == null || !setting.canEdit || _saving) return;
    if (_selected.length == _initial.length &&
        _selected.every(_initial.contains)) {
      showJmMessage(context, '请至少修改一个需要屏蔽的标签');
      return;
    }
    setState(() => _saving = true);
    try {
      final ordered = setting.tagList
          .map((item) => item.tag)
          .where(_selected.contains)
          .toList(growable: false);
      final result = await context
          .read<JmAppController>()
          .api
          .updateTagBlockSetting(tags: ordered);
      if (!mounted) return;
      if (!result.success) {
        showJmMessage(context, result.message, error: true);
        return;
      }
      showJmMessage(
        context,
        result.message.isEmpty ? '标签屏蔽设置已更新' : result.message,
      );
      await _load();
    } catch (error) {
      if (mounted) showJmMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAppController>();
    final setting = _setting;
    return Scaffold(
      appBar: AppBar(title: const Text('标签屏蔽')),
      body: SafeArea(
        top: false,
        child: JmContentFrame(
          maxWidth: 820,
          child: !controller.isLoggedIn
              ? JmEmptyState(
                  icon: Icons.login_rounded,
                  title: '登录后管理标签屏蔽',
                  message: '屏蔽设置会同步到官方账号，并在支持的浏览列表中生效。',
                  action: FilledButton(
                    onPressed: _login,
                    child: const Text('登录'),
                  ),
                )
              : _loading
              ? const JmLoading(label: '正在读取标签屏蔽')
              : _error != null
              ? JmErrorState(message: _error!, onRetry: _load)
              : setting == null
              ? const JmEmptyState(title: '暂无标签屏蔽设置')
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                  children: [
                    JmPanel(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: JmColors.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.visibility_off_outlined,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '隐藏不想看到的标签',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '等级 8 开放编辑；每次确认后按官方时间限制再次修改。',
                                  style: TextStyle(
                                    color: context.jmMuted,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _StatusPanel(setting: setting),
                    const SizedBox(height: 14),
                    if (setting.tagList.isEmpty)
                      const JmEmptyState(
                        icon: Icons.label_off_outlined,
                        title: '暂无可屏蔽标签',
                        message: '官方当前没有返回可编辑的标签列表。',
                      )
                    else
                      JmPanel(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                        child: Column(
                          children: [
                            for (final item in setting.tagList)
                              SwitchListTile.adaptive(
                                key: ValueKey('jm-tag-block-${item.tag}'),
                                value: _selected.contains(item.tag),
                                onChanged: setting.canEdit && !_saving
                                    ? (_) => _toggle(item.tag)
                                    : null,
                                title: Text(
                                  item.tag,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  setting.canEdit
                                      ? '关闭后该标签不再主动出现在浏览列表中'
                                      : '当前不可编辑',
                                  style: const TextStyle(fontSize: 9.5),
                                ),
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                              ),
                          ],
                        ),
                      ),
                    if (setting.tagList.isNotEmpty && setting.canEdit) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const ValueKey('jm-tag-block-save'),
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(
                          _saving ? '正在保存' : '确认屏蔽 · ${_selected.length} 个',
                        ),
                      ),
                    ],
                    if (!setting.canEdit) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('刷新状态'),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.setting});

  final JmTagBlockSetting setting;

  @override
  Widget build(BuildContext context) {
    final locked = !setting.levelOk || setting.level < 8;
    final next = setting.confirmNextPreview.isNotEmpty
        ? setting.confirmNextPreview
        : setting.nextEditableAt;
    return JmPanel(
      color: locked
          ? JmColors.gold.withValues(alpha: 0.1)
          : context.jmSurfaceMuted,
      border: false,
      padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            locked ? Icons.lock_outline_rounded : Icons.schedule_rounded,
            size: 19,
            color: locked ? JmColors.gold : context.jmMuted,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              locked
                  ? (setting.lockReason.isNotEmpty
                        ? setting.lockReason
                        : '等级 8 开放使用')
                  : setting.canEdit
                  ? '当前可编辑；确认后请等待官方限制时间结束再修改。'
                  : next.isNotEmpty
                  ? '下次可修改时间：$next'
                  : setting.lastConfirmAt.isNotEmpty
                  ? '上次修改时间：${setting.lastConfirmAt}'
                  : '当前暂不可修改，请稍后刷新。',
              style: TextStyle(
                color: locked ? JmColors.gold : context.jmMuted,
                fontSize: 10.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
