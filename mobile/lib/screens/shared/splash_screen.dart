import 'dart:async';

import 'package:clerk_flutter/clerk_flutter.dart' as clerk;
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../services/api.dart';
import '../auth/google_role_selection_screen.dart';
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
    final minDelay = Future.delayed(const Duration(milliseconds: 1600));
    Widget destination = const OnboardingScreen();

    try {
      final hasLocal = await Api.hasSession;
      if (hasLocal) {
        destination = const MainShell();
      } else {
        destination = await _recoverFromClerk() ?? const OnboardingScreen();
      }
    } catch (_) {
      await Api.clearLocalSession();
      destination = const OnboardingScreen();
    }

    await minDelay;
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, animation, __) => destination,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  Future<Widget?> _recoverFromClerk() async {
    const clerkKey = String.fromEnvironment('CLERK_PUBLISHABLE_KEY');
    if (clerkKey.isEmpty) return null;
    // ClerkAuth may still be initializing; wait briefly.
    clerk.ClerkAuthState? authState;
    for (var i = 0; i < 20; i++) {
      if (!mounted) return null;
      try {
        authState = clerk.ClerkAuth.of(context);
        break;
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 150));
      }
    }
    if (authState == null) return null;
    // wait for Clerk to hydrate session
    for (var i = 0; i < 20 && !authState.isSignedIn; i++) {
      await Future.delayed(const Duration(milliseconds: 150));
      if (!mounted) return null;
    }
    if (!authState.isSignedIn) return null;
    final session = await authState.sessionToken();
    final clerkJwt = session.jwt;
    final result = await Api.exchangeClerkSession(clerkJwt);
    if (result['requiresRoleSelection'] == true) {
      final profile = result['profile'] is Map
          ? Map<String, dynamic>.from(result['profile'] as Map)
          : <String, dynamic>{};
      return GoogleRoleSelectionScreen(
        clerkToken: clerkJwt,
        initialName: profile['nama']?.toString(),
        email: profile['email']?.toString(),
      );
    }
    final token = result['token']?.toString();
    final user = result['user'];
    if (token == null || token.isEmpty || user is! Map) return null;
    final account = Map<String, dynamic>.from(user);
    final role = account['role']?.toString();
    if (role != 'petani' && role != 'pembeli') return null;
    await Api.saveSession(token, account);
    return const MainShell();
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
