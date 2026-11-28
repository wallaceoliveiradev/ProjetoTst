import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile/src/screens/login_screen.dart';
import 'package:mobile/src/services/api_client.dart';
import 'package:mobile/src/theme/app_theme.dart';

final _navigatorKey = GlobalKey<NavigatorState>();

void main() {
  ApiClient.instance.setUnauthorizedHandler(_retornarAoLogin);
  runApp(const MyApp());
}

void _retornarAoLogin() {
  final navigator = _navigatorKey.currentState;
  if (navigator == null) return;

  unawaited(
    navigator.pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Crisântemos SST',
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      home: const LoginScreen(),
    );
  }
}
