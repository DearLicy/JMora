import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/jm_update_service.dart';
import '../theme/jm_theme.dart';

Future<void> showJmUpdateSheet(
  BuildContext context,
  JmUpdateCheckResult result, {
  bool automatic = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _JmUpdateSheet(result: result, automatic: automatic),
  );
}

class _JmUpdateSheet extends StatelessWidget {
  const _JmUpdateSheet({required this.result, required this.automatic});

  final JmUpdateCheckResult result;
  final bool automatic;

  Future<void> _openRelease(BuildContext context, {bool direct = false}) async {
    final release = result.release;
    final target = direct
        ? release.downloadUrlFor(defaultTargetPlatform)
        : release.htmlUrl;
    final uri = Uri.tryParse(target);
    if (uri == null) return;
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('暂时无法打开下载链接')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final release = result.release;
    final body = JmUpdateService.plainReleaseBody(release.body);
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: JmColors.accent.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.system_update_alt_rounded,
                      color: JmColors.accent,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.hasUpdate ? '发现新版本' : '已经是最新版本',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '当前 v${result.currentVersion}  ·  最新 ${release.tagName}',
                          style: const TextStyle(
                            color: JmColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                release.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (body.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  body,
                  maxLines: 12,
                  overflow: TextOverflow.fade,
                  style: const TextStyle(
                    color: JmColors.muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
              if (automatic) ...[
                const SizedBox(height: 12),
                const Text(
                  '启动时会自动检查更新；你也可以在“我的 > 检查更新”中手动查看。',
                  style: TextStyle(
                    color: JmColors.muted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              if (result.hasUpdate) ...[
                FilledButton.icon(
                  onPressed: () => _openRelease(
                    context,
                    direct:
                        !kIsWeb &&
                        defaultTargetPlatform == TargetPlatform.android,
                  ),
                  icon: const Icon(Icons.download_rounded),
                  label: Text(
                    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
                        ? '下载 Android 更新'
                        : '打开 Release 页面',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _openRelease(context),
                  child: const Text('查看全部更新说明'),
                ),
              ] else
                FilledButton.tonal(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text('知道了'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
