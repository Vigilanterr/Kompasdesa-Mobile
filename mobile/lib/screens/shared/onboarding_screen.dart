import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../core/app_theme.dart';
import '../../core/locale_controller.dart';
import '../../l10n/app_localizations.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  List<_OnboardingPage> _pages(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      _OnboardingPage(
        title: l10n.onboarding_title1,
        description: l10n.onboarding_desc1,
        lottieAsset: 'assets/animations/Delivered.json',
        icon: Icons.agriculture_outlined,
        accent: AppTheme.primary,
      ),
      _OnboardingPage(
        title: l10n.onboarding_title2,
        description: l10n.onboarding_desc2,
        lottieAsset: 'assets/animations/Business.json',
        icon: Icons.handshake_outlined,
        accent: AppTheme.gold,
      ),
      _OnboardingPage(
        title: l10n.onboarding_title3,
        description: l10n.onboarding_desc3,
        lottieAsset: 'assets/animations/OnBoardingAnimation.json',
        icon: Icons.storefront_outlined,
        accent: AppTheme.darkGreen,
      ),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goToRegister() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _skipToLastPage(int lastIndex) {
    _controller.animateToPage(
      lastIndex,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  Future<void> _switchLocale(Locale locale) async {
    await LocaleController.instance.setLocale(locale);
    if (!mounted) return;
    setState(() {});
  }

  Locale _currentLocale() {
    final loc = LocaleController.instance.locale.value;
    return loc.languageCode == 'en' ? const Locale('en') : const Locale('id');
  }

  Widget _languageSelector() {
    final current = _currentLocale();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppTheme.radius,
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Locale>(
          value: current,
          onChanged: (Locale? newLocale) {
            if (newLocale == null) return;
            _switchLocale(newLocale);
          },
          items: const [
            DropdownMenuItem<Locale>(
              value: Locale('id'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.flag_outlined,
                    size: 18,
                    color: AppTheme.primary,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'ID',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            DropdownMenuItem<Locale>(
              value: Locale('en'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.flag_outlined,
                    size: 18,
                    color: AppTheme.textSecondary,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'EN',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          icon: const SizedBox.shrink(),
          elevation: 0,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pages = _pages(context);
    final isLast = _page == pages.length - 1;
    final isEn = _currentLocale().languageCode == 'en';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header: Logo di kiri, Language Selector di kanan
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/logo_warna.png',
                    height: 38,
                    width: 38,
                  ),
                  const Spacer(),
                  _languageSelector(),
                ],
              ),
            ),

            // Konten Slide
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (value) => setState(() => _page = value),
                itemBuilder: (context, index) =>
                    _PageContent(page: pages[index]),
              ),
            ),

            // Indikator Halaman (Dots)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(pages.length, (index) {
                final active = index == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 7,
                  width: active ? 22 : 7,
                  decoration: BoxDecoration(
                    color: active ? AppTheme.primary : AppTheme.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),

            // Area Tombol Bawah
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        if (isLast) {
                          _goToRegister();
                        } else {
                          _controller.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      },
                      child: Text(
                        isLast ? l10n.common_startNow : l10n.common_continue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 40,
                    child: isLast
                        ? TextButton(
                            onPressed: _goToLogin,
                            child: Text.rich(
                              TextSpan(
                                text: isEn
                                    ? 'Already have an account? '
                                    : 'Sudah punya akun? ',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                                children: [
                                  TextSpan(
                                    text: isEn ? 'Login' : 'Masuk',
                                    style: const TextStyle(
                                      color: AppTheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : TextButton(
                            onPressed: () => _skipToLastPage(pages.length - 1),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.textSecondary,
                            ),
                            child: Text(isEn ? 'Skip' : 'Lewati'),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage {
  final String title;
  final String description;
  final String lottieAsset;
  final IconData icon;
  final Color accent;

  const _OnboardingPage({
    required this.title,
    required this.description,
    required this.lottieAsset,
    required this.icon,
    required this.accent,
  });
}

class _PageContent extends StatelessWidget {
  final _OnboardingPage page;
  const _PageContent({required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 220,
            child: Lottie.asset(
              page.lottieAsset,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  Icon(page.icon, size: 120, color: page.accent),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              height: 1.25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: AppTheme.darkGreen,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            page.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}