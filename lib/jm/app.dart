import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api/jm_api.dart';
import 'auth/jm_app_controller.dart';
import 'auth/jm_preferences_controller.dart';
import 'pages/root_shell.dart';
import 'services/jm_announcement_service.dart';
import 'theme/jm_theme.dart';

class JmAppBootstrap extends StatefulWidget {
  const JmAppBootstrap({super.key, required this.preferences, this.api});

  final SharedPreferences preferences;
  final JmApi? api;

  @override
  State<JmAppBootstrap> createState() => _JmAppBootstrapState();
}

class _JmAppBootstrapState extends State<JmAppBootstrap> {
  late final JmApi _api = widget.api ?? JmApi();
  late final JmAppController _controller = JmAppController(
    widget.preferences,
    _api,
  );
  late final JmThemeController _theme = JmThemeController(widget.preferences);
  late final JmPreferencesController _preferences = JmPreferencesController(
    widget.preferences,
  );

  @override
  void initState() {
    super.initState();
    _controller.bootstrap();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<JmApi>.value(value: _api),
        ChangeNotifierProvider<JmAppController>.value(value: _controller),
        ChangeNotifierProvider<JmThemeController>.value(value: _theme),
        ChangeNotifierProvider<JmPreferencesController>.value(
          value: _preferences,
        ),
        ChangeNotifierProvider<JmAnnouncementController>(
          create: (_) =>
              JmAnnouncementController(widget.preferences)..bootstrap(),
        ),
      ],
      child: const _JmMaterialApp(),
    );
  }
}

class _JmMaterialApp extends StatelessWidget {
  const _JmMaterialApp();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JmAppController>();
    final theme = context.watch<JmThemeController>();
    final preferences = context.watch<JmPreferencesController>();
    return MaterialApp(
      title: 'JMora',
      debugShowCheckedModeBanner: false,
      theme: buildJmTheme(Brightness.light),
      darkTheme: buildJmTheme(Brightness.dark),
      themeMode: theme.mode,
      scrollBehavior: const JmScrollBehavior(),
      locale: Locale('zh', preferences.language == 'CN' ? 'CN' : 'TW'),
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('zh', 'TW'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: controller.booting
          ? _JmSplash(slow: controller.bootSlow, onRetry: controller.retry)
          : controller.bootError != null
          ? _JmBootError(
              message: controller.bootError!,
              onRetry: controller.retry,
            )
          : const JmRootShell(),
    );
  }
}

class _JmSplash extends StatelessWidget {
  const _JmSplash({required this.slow, required this.onRetry});

  final bool slow;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(
                  'assets/brand/jm_logo.png',
                  width: 112,
                  height: 112,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'JMora',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '禁漫 · 无广告阅读',
                style: TextStyle(color: JmColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 30),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: JmColors.accent,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                '正在准备线路与内容',
                style: TextStyle(color: JmColors.muted, fontSize: 11),
              ),
              if (slow) ...[
                const SizedBox(height: 14),
                const Text('连接比平时久'),
                const Text('你可以继续等待，或重新连接。'),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: onRetry, child: const Text('重新连接')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _JmBootError extends StatelessWidget {
  const _JmBootError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  color: JmColors.accentSoft,
                  size: 46,
                ),
                const SizedBox(height: 18),
                const Text(
                  '线路还没有连上',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 9),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: JmColors.muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('重新连接'),
                ),
                if (kIsWeb) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://github.com/DearLicy/JMora/blob/main/docs/WEB_CORS_RELAY.md',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 15),
                    label: const Text('查看 Web 中继说明'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
