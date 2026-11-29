import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'screens/shared/splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'KompasDesa',
    theme: AppTheme.light,
    home: const SplashScreen(),
  );
}
