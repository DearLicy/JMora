import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'jm/app.dart';
import 'jm/utils/jm_http_overrides.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureJmProxy();
  final preferences = await SharedPreferences.getInstance();
  runApp(JmAppBootstrap(preferences: preferences));
}
