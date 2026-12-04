import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/jm_app_controller.dart';
import '../models/jm_models.dart';
import '../theme/jm_theme.dart';
import '../utils/jm_format.dart';
import '../widgets/jm_pressable.dart';
import '../widgets/jm_widgets.dart';

Future<void> showJmRoutesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const JmRoutesSheet(),
  );
}

class JmRoutesSheet extends StatefulWidget {
  const JmRoutesSheet({super.key});

  @override
  State<JmRoutesSheet> createState() => _JmRoutesSheetState();
}

class _JmRoutesSheetState extends State<JmRoutesSheet> {
  List<JmRoute> _routes = const [];
  bool _testing = false;
  String? _selectedHost;

  @override
  void initState() {
    super.initState();
    final controller = context.read<JmAppController>();
    _routes = controller.routes;
    _selectedHost = controller.selectedRoute?.host;
  }

  Future<void> _test() async {
    if (_testing) return;
    setState(() => _testing = true);
    try {
      final routes = await context.read<JmAppController>().refreshRoutes();
      if (!mounted) return;
      setState(() {
        _routes = routes;
        _testing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _testing = false);
      showJmMessage(context, error.toString(), error: true);
    }
  }

  Future<void> _apply(JmRoute route) async {
    setState(() => _selectedHost = route.host);
    await context.read<JmAppController>().selectRoute(route);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _autoSelect() async {
    await _test();
    if (!mounted || _routes.isEmpty) return;
    final available =
        _routes.where((route) => route.status != JmRouteStatus.offline).toList()
          ..sort(
            (a, b) => (a.latencyMs ?? 999999).compareTo(b.latencyMs ?? 999999),
          );
    final route = available.isNotEmpty ? available.first : _routes.first;
    await _apply(route);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.watch<JmAppController>();
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.5);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        8,
        22,
        MediaQuery.viewInsetsOf(context).bottom + 22,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('线路与图源', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 3),
                    Text(
                      '每次启动前测速，自动使用最低延迟线路',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _testing ? null : _test,
                icon: _testing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.speed_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 390),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _routes.length,
              separatorBuilder: (context, index) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final route = _routes[index];
                final selected = _selectedHost == route.host;
                return _RouteTile(
                  route: route,
                  selected: selected,
                  onTap: () => _apply(route),
                );
              },
            ),
          ),
          if (controller.settings.imageSources.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('应用图源', style: theme.textTheme.titleMedium),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: controller.settings.imageSources
                  .map(
                    (source) => JmTagChip(
                      text: source.title,
                      active: source.key == controller.api.selectedImageSource,
                      onTap: () => controller.changeImageSource(source.key),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _testing ? null : _test,
                  icon: const Icon(Icons.network_check_rounded),
                  label: const Text('只测速'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _testing ? null : _autoSelect,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('自动选择'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RouteTile extends StatelessWidget {
  const _RouteTile({
    required this.route,
    required this.selected,
    required this.onTap,
  });

  final JmRoute route;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = switch (route.status) {
      JmRouteStatus.smooth => ('顺畅', JmColors.mint),
      JmRouteStatus.normal => ('正常', JmColors.gold),
      JmRouteStatus.slow => ('较慢', JmColors.accentSoft),
      JmRouteStatus.offline => (
        '不可用',
        theme.colorScheme.onSurface.withValues(alpha: 0.3),
      ),
      JmRouteStatus.testing => ('测速中', JmColors.gold),
      JmRouteStatus.unknown => (
        '未测速',
        theme.colorScheme.onSurface.withValues(alpha: 0.38),
      ),
    };
    return Material(
      color: selected
          ? JmColors.accent.withValues(alpha: 0.09)
          : theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(17),
      child: JmPressable(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        semanticLabel: route.name,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: status.$2,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      route.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      route.host,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.45,
                        ),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    status.$1,
                    style: TextStyle(
                      color: status.$2,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    jmLatency(route.latencyMs),
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.check_circle_rounded,
                  color: JmColors.accent,
                  size: 18,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
