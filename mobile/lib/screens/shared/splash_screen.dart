import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../services/api.dart';
import './main_shell.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _logo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _dots = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _logo.forward();
    _dots.repeat();
    _start();
  }

  Future<void> _start() async {
    final token = await Api.token;
    final user = await Api.savedUser;
    final valid =
        token != null &&
        token.isNotEmpty &&
        user != null &&
        (user['role'] == 'petani' || user['role'] == 'pembeli');

    await Future.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, animation, __) =>
            valid ? const MainShell() : const OnboardingScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _logo.dispose();
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FadeTransition(
              opacity: _logo,
              child: ScaleTransition(
                scale: CurvedAnimation(
                  parent: _logo,
                  curve: Curves.easeOutBack,
                ),
                child: Image.asset(
                  'assets/images/logo_warna.png',
                  width: 132,
                  height: 132,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Kompas',
                    style: TextStyle(color: AppTheme.darkGreen),
                  ),
                  TextSpan(
                    text: 'Desa',
                    style: TextStyle(color: AppTheme.gold),
                  ),
                ],
              ),
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tagline,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 54),
            AnimatedBuilder(
              animation: _dots,
              builder: (context, _) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (index) {
                  final value = (_dots.value * 3 - index).abs();
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.gold.withValues(
                        alpha: (1 - value).clamp(0.2, 1.0).toDouble(),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
