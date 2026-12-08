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



// Task Memperbaiki kesuluruhan UI di Aktor Pembeli
// 1. Halaman Beranda : 
// - Banner yang di navbar hapus, banner panen segar langsung dari petani hapus aja jadi navbar search bar dan juga keranjang aja kayak toko pedia, dan akses cepat hapuis aja jadi navbar bawhnya lgsg kategori simple aje
// - Detail Komoditas, hilangkan ajukan negoasiasi di halaman tsb karena negosiasi hanya di chat dan juga tombol beli langsung dan tambah keranjangnya di flex jadi ngikut walau di scroll tidak stay dan juga ada kayak lainya di toko ini tapi dia bisa geser ke kanan dan ada tombol lihat semua yang lgsg di arahkan ke toko petaninya dan posisinya di atas ulasan dan juga ketika tambah ke keranjang ada pop up mncul gitu kayak berhasil dimasukan ke keranjang terus show beberapa produk dari petani lain kayak cocok buat kamu juga nih intinmyta kyk tokped trs jg ada button cek keranjang biar bs langsung ke keranjangnye
// - Halaman keranjang, perbaiki ui nya kayak di pisah ini dari petani mana dan bisa select productnya gak ux banget nih terus juga tombol buat pesanan nya gak gitu harusnya di bawah yg kayak tokopedia gitu dah sebagus itu kurang lebiih dan juga di halaman keranjang masi ada kaya recom,ended produk kaya mungkin kamu suka ini juga 
// - Halaman checkout, posisi layoutnya paling atas tuh ada alamat pengiriman jadi disitu bisa input alamat dan ketika di klik bisa milih alamat anjir kayak bisa add address jadi bisa ke banyak alamat gitu pengiriman nya, dan ketika di add ada nama penerima, nomor hp, alamat lengklap dan kayak live google mapsnya gitu lu sesuain dah jadi kalau di cari misal cipayung ada titik nya gitu sesuai alamat coba mungkin ada api key nya dan juga ada catatan untuk kurir, kan ada 2 opsi mau ambil sendiri atau pengiriman nah kalau ambil sendiri yaudah gk ush input alamat, sesuaikan aja dah alurnya pokonya harus ux banget lu jgn batu
// - Ketika payment midtrans sudah bisa 100% entah pake sdk atau apadah elu coba aja sendiri pokonya harus bisa sampe munculin snap nya gak usah ke web ttp di app, dan alurnya sesuaikan lagi yang paling bagus deh
// - Halaman profile berarti di sesuaikan lah ya kaya alamat utamanya bisa di tambah" dll intinya miripin ui tokopedia di halaman profilenya 

// DARI SINI PLS BANGET GUA MOHON UNTUK DI SELESAIKAN SEBAGUS MUNGKIN DAN SE UX MUNGKIN INI UDAH TENGGAT BGT KALAU PERLU BIAR AI NYA AKURAT DAN SESUAI KEMAUAN GUA KAYAK DI BUAT AGENTS.MD TERUS PHASE 1 2 3 LU KASI TUTORIALNYA AJE INTIYNYA REFRENSEI UI TOKOPEDIA APP SEBAGUS ITU JUGA ANJIR INI UDH MEOPET BGET ASLI
// INTINYA DI ANALISA DULU SELURUH FILENYA BIAR SESUAI DAN TIDAK ADA MISKOM DAN UNTUK BACKEND JUGAU DAH PAKE ENDPOINT DI DEPLOTY JADI KALAU ADA PERRUBAHAN COM,MIT DAN PUSH YANG JELASD DENGAN PESAN YUANG JELAS DAN JUGA AKUN GUA VIGILANTERR BIAR AI GAK UIKUT BERKONJTRIBUSI