import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appName.
  ///
  /// In id, this message translates to:
  /// **'KompasDesa'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In id, this message translates to:
  /// **'Hasil petani, langsung ke pembeli'**
  String get tagline;

  /// No description provided for @common_continue.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get common_continue;

  /// No description provided for @common_skip.
  ///
  /// In id, this message translates to:
  /// **'Lewati'**
  String get common_skip;

  /// No description provided for @common_startNow.
  ///
  /// In id, this message translates to:
  /// **'Mulai Sekarang'**
  String get common_startNow;

  /// No description provided for @common_save.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get common_save;

  /// No description provided for @common_cancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get common_cancel;

  /// No description provided for @common_close.
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get common_close;

  /// No description provided for @common_yes.
  ///
  /// In id, this message translates to:
  /// **'Ya'**
  String get common_yes;

  /// No description provided for @common_no.
  ///
  /// In id, this message translates to:
  /// **'Tidak'**
  String get common_no;

  /// No description provided for @common_delete.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get common_delete;

  /// No description provided for @common_edit.
  ///
  /// In id, this message translates to:
  /// **'Ubah'**
  String get common_edit;

  /// No description provided for @common_confirm.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi'**
  String get common_confirm;

  /// No description provided for @common_retry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get common_retry;

  /// No description provided for @common_loading.
  ///
  /// In id, this message translates to:
  /// **'Memuat data...'**
  String get common_loading;

  /// No description provided for @common_processing.
  ///
  /// In id, this message translates to:
  /// **'Memproses...'**
  String get common_processing;

  /// No description provided for @common_search.
  ///
  /// In id, this message translates to:
  /// **'Cari'**
  String get common_search;

  /// No description provided for @common_all.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get common_all;

  /// No description provided for @common_seeAll.
  ///
  /// In id, this message translates to:
  /// **'Lihat semua'**
  String get common_seeAll;

  /// No description provided for @common_optional.
  ///
  /// In id, this message translates to:
  /// **'(opsional)'**
  String get common_optional;

  /// No description provided for @common_success.
  ///
  /// In id, this message translates to:
  /// **'Berhasil'**
  String get common_success;

  /// No description provided for @common_error.
  ///
  /// In id, this message translates to:
  /// **'Terjadi kesalahan'**
  String get common_error;

  /// No description provided for @common_back.
  ///
  /// In id, this message translates to:
  /// **'Kembali'**
  String get common_back;

  /// No description provided for @nav_home.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get nav_home;

  /// No description provided for @nav_explore.
  ///
  /// In id, this message translates to:
  /// **'Jelajahi'**
  String get nav_explore;

  /// No description provided for @nav_chat.
  ///
  /// In id, this message translates to:
  /// **'Chat'**
  String get nav_chat;

  /// No description provided for @nav_orders.
  ///
  /// In id, this message translates to:
  /// **'Pesanan'**
  String get nav_orders;

  /// No description provided for @nav_profile.
  ///
  /// In id, this message translates to:
  /// **'Profil'**
  String get nav_profile;

  /// No description provided for @home_greeting.
  ///
  /// In id, this message translates to:
  /// **'Halo'**
  String get home_greeting;

  /// No description provided for @home_subtitle.
  ///
  /// In id, this message translates to:
  /// **'Temukan hasil panen terbaru dari petani'**
  String get home_subtitle;

  /// No description provided for @home_searchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari sayur, buah, atau hasil panen...'**
  String get home_searchHint;

  /// No description provided for @home_bannerTitle.
  ///
  /// In id, this message translates to:
  /// **'Panen Segar, Langsung dari Petani.'**
  String get home_bannerTitle;

  /// No description provided for @home_bannerDesc.
  ///
  /// In id, this message translates to:
  /// **'Hasil pertanian berkualitas dengan harga transparan. Hubungi petani dan negosiasikan kebutuhanmu.'**
  String get home_bannerDesc;

  /// No description provided for @home_quickAccess.
  ///
  /// In id, this message translates to:
  /// **'Akses cepat'**
  String get home_quickAccess;

  /// No description provided for @home_quickExplore.
  ///
  /// In id, this message translates to:
  /// **'Jelajahi Produk'**
  String get home_quickExplore;

  /// No description provided for @home_quickFarmer.
  ///
  /// In id, this message translates to:
  /// **'Cari Petani'**
  String get home_quickFarmer;

  /// No description provided for @home_quickOrders.
  ///
  /// In id, this message translates to:
  /// **'Pesanan'**
  String get home_quickOrders;

  /// No description provided for @home_quickNegotiation.
  ///
  /// In id, this message translates to:
  /// **'Negosiasi'**
  String get home_quickNegotiation;

  /// No description provided for @home_latestHarvest.
  ///
  /// In id, this message translates to:
  /// **'Hasil Panen Terbaru'**
  String get home_latestHarvest;

  /// No description provided for @home_recommended.
  ///
  /// In id, this message translates to:
  /// **'Rekomendasi Produk'**
  String get home_recommended;

  /// No description provided for @home_category.
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get home_category;

  /// No description provided for @home_farmers.
  ///
  /// In id, this message translates to:
  /// **'Petani pilihan'**
  String get home_farmers;

  /// No description provided for @home_viewAll.
  ///
  /// In id, this message translates to:
  /// **'Lihat semua'**
  String get home_viewAll;

  /// No description provided for @nav_products.
  ///
  /// In id, this message translates to:
  /// **'Produk'**
  String get nav_products;

  /// No description provided for @nav_dashboard.
  ///
  /// In id, this message translates to:
  /// **'Dasbor'**
  String get nav_dashboard;

  /// No description provided for @nav_harvest.
  ///
  /// In id, this message translates to:
  /// **'Panen'**
  String get nav_harvest;

  /// No description provided for @onboarding_title1.
  ///
  /// In id, this message translates to:
  /// **'Dari Petani,\nLangsung ke Anda'**
  String get onboarding_title1;

  /// No description provided for @onboarding_desc1.
  ///
  /// In id, this message translates to:
  /// **'Temukan hasil panen segar langsung dari petani lokal tanpa rantai distribusi yang panjang.'**
  String get onboarding_desc1;

  /// No description provided for @onboarding_title2.
  ///
  /// In id, this message translates to:
  /// **'Harga Adil,\nKualitas Terjaga'**
  String get onboarding_title2;

  /// No description provided for @onboarding_desc2.
  ///
  /// In id, this message translates to:
  /// **'Bandingkan komoditas, bernegosiasi langsung, dan dapatkan harga terbaik untuk kedua pihak.'**
  String get onboarding_desc2;

  /// No description provided for @onboarding_title3.
  ///
  /// In id, this message translates to:
  /// **'Bangun Kemitraan\nJangka Panjang'**
  String get onboarding_title3;

  /// No description provided for @onboarding_desc3.
  ///
  /// In id, this message translates to:
  /// **'Terhubung dengan petani dan pembeli terpercaya, lengkap dengan ulasan dan riwayat transaksi.'**
  String get onboarding_desc3;

  /// No description provided for @onboarding_haveAccount.
  ///
  /// In id, this message translates to:
  /// **'Belum punya akun? Daftar'**
  String get onboarding_haveAccount;

  /// No description provided for @onboarding_language.
  ///
  /// In id, this message translates to:
  /// **'Bahasa'**
  String get onboarding_language;

  /// No description provided for @auth_welcomeBack.
  ///
  /// In id, this message translates to:
  /// **'Selamat datang kembali!'**
  String get auth_welcomeBack;

  /// No description provided for @auth_loginSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Masuk ke akun KompasDesa untuk mulai terhubung langsung dengan petani dan pembeli.'**
  String get auth_loginSubtitle;

  /// No description provided for @auth_email.
  ///
  /// In id, this message translates to:
  /// **'Email'**
  String get auth_email;

  /// No description provided for @auth_emailHint.
  ///
  /// In id, this message translates to:
  /// **'Masukkan email kamu'**
  String get auth_emailHint;

  /// No description provided for @auth_password.
  ///
  /// In id, this message translates to:
  /// **'Password'**
  String get auth_password;

  /// No description provided for @auth_passwordHint.
  ///
  /// In id, this message translates to:
  /// **'Masukkan password'**
  String get auth_passwordHint;

  /// No description provided for @auth_login.
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get auth_login;

  /// No description provided for @auth_noAccount.
  ///
  /// In id, this message translates to:
  /// **'Belum punya akun?'**
  String get auth_noAccount;

  /// No description provided for @auth_registerNow.
  ///
  /// In id, this message translates to:
  /// **'Daftar sekarang'**
  String get auth_registerNow;

  /// No description provided for @auth_register.
  ///
  /// In id, this message translates to:
  /// **'Daftar'**
  String get auth_register;

  /// No description provided for @auth_name.
  ///
  /// In id, this message translates to:
  /// **'Nama'**
  String get auth_name;

  /// No description provided for @auth_nameHint.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nama lengkap'**
  String get auth_nameHint;

  /// No description provided for @auth_role.
  ///
  /// In id, this message translates to:
  /// **'Daftar sebagai'**
  String get auth_role;

  /// No description provided for @auth_buyer.
  ///
  /// In id, this message translates to:
  /// **'Pembeli'**
  String get auth_buyer;

  /// No description provided for @auth_farmer.
  ///
  /// In id, this message translates to:
  /// **'Petani'**
  String get auth_farmer;

  /// No description provided for @auth_haveAccount.
  ///
  /// In id, this message translates to:
  /// **'Sudah punya akun?'**
  String get auth_haveAccount;

  /// No description provided for @auth_loginNow.
  ///
  /// In id, this message translates to:
  /// **'Masuk sekarang'**
  String get auth_loginNow;

  /// No description provided for @auth_emailRequired.
  ///
  /// In id, this message translates to:
  /// **'Email wajib diisi'**
  String get auth_emailRequired;

  /// No description provided for @auth_emailInvalid.
  ///
  /// In id, this message translates to:
  /// **'Format email tidak valid'**
  String get auth_emailInvalid;

  /// No description provided for @auth_passwordRequired.
  ///
  /// In id, this message translates to:
  /// **'Password wajib diisi'**
  String get auth_passwordRequired;

  /// No description provided for @auth_nameRequired.
  ///
  /// In id, this message translates to:
  /// **'Nama wajib diisi'**
  String get auth_nameRequired;

  /// No description provided for @auth_registerSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Buat akun untuk mulai membeli atau menjual hasil pertanian.'**
  String get auth_registerSubtitle;

  /// No description provided for @auth_registerEmailTitle.
  ///
  /// In id, this message translates to:
  /// **'Mulai dengan email kamu'**
  String get auth_registerEmailTitle;

  /// No description provided for @auth_registerEmailSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Masukkan email aktif yang akan kamu gunakan untuk masuk ke KompasDesa.'**
  String get auth_registerEmailSubtitle;

  /// No description provided for @auth_registerEmailHint.
  ///
  /// In id, this message translates to:
  /// **'Pastikan email dapat kamu akses untuk menerima informasi akun.'**
  String get auth_registerEmailHint;

  /// No description provided for @auth_registerRoleTitle.
  ///
  /// In id, this message translates to:
  /// **'Kamu ingin bergabung sebagai apa?'**
  String get auth_registerRoleTitle;

  /// No description provided for @auth_registerRoleSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih peran yang paling sesuai dengan kebutuhanmu di KompasDesa.'**
  String get auth_registerRoleSubtitle;

  /// No description provided for @auth_registerRoleHint.
  ///
  /// In id, this message translates to:
  /// **'Pilihan ini akan menentukan fitur dan tampilan utama akunmu.'**
  String get auth_registerRoleHint;

  /// No description provided for @auth_registerNameTitle.
  ///
  /// In id, this message translates to:
  /// **'Kami harus memanggilmu siapa?'**
  String get auth_registerNameTitle;

  /// No description provided for @auth_registerNameSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Tentukan nama panggilan yang akan digunakan saat KompasDesa menyapamu.'**
  String get auth_registerNameSubtitle;

  /// No description provided for @auth_displayName.
  ///
  /// In id, this message translates to:
  /// **'Nama panggilan'**
  String get auth_displayName;

  /// No description provided for @auth_displayNameHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Haidar'**
  String get auth_displayNameHint;

  /// No description provided for @auth_displayNameHelp.
  ///
  /// In id, this message translates to:
  /// **'Nama ini akan ditampilkan di beranda, profil, dan interaksi dengan pengguna lain.'**
  String get auth_displayNameHelp;

  /// No description provided for @auth_displayNamePreview.
  ///
  /// In id, this message translates to:
  /// **'Pratinjau nama di aplikasi'**
  String get auth_displayNamePreview;

  /// No description provided for @auth_displayNamePreviewEmpty.
  ///
  /// In id, this message translates to:
  /// **'Nama kamu akan muncul di sini'**
  String get auth_displayNamePreviewEmpty;

  /// No description provided for @auth_registerPasswordTitle.
  ///
  /// In id, this message translates to:
  /// **'Amankan akunmu'**
  String get auth_registerPasswordTitle;

  /// No description provided for @auth_registerPasswordSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Buat password yang kuat agar akun KompasDesa tetap terlindungi.'**
  String get auth_registerPasswordSubtitle;

  /// No description provided for @auth_passwordSecurityHint.
  ///
  /// In id, this message translates to:
  /// **'Gunakan minimal 8 karakter. Hindari memakai password yang sama dengan akun lain.'**
  String get auth_passwordSecurityHint;

  /// No description provided for @auth_roleRequired.
  ///
  /// In id, this message translates to:
  /// **'Pilih peran terlebih dahulu untuk melanjutkan.'**
  String get auth_roleRequired;

  /// No description provided for @auth_nextStep.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan'**
  String get auth_nextStep;

  /// No description provided for @auth_stepLabel.
  ///
  /// In id, this message translates to:
  /// **'Langkah'**
  String get auth_stepLabel;

  /// No description provided for @auth_showPassword.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan password'**
  String get auth_showPassword;

  /// No description provided for @auth_hidePassword.
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan password'**
  String get auth_hidePassword;

  /// No description provided for @auth_brandSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Menghubungkan hasil bumi'**
  String get auth_brandSubtitle;

  /// No description provided for @auth_registerTitle.
  ///
  /// In id, this message translates to:
  /// **'Bergabung dengan KompasDesa'**
  String get auth_registerTitle;

  /// No description provided for @auth_nameMin.
  ///
  /// In id, this message translates to:
  /// **'Nama minimal 3 karakter'**
  String get auth_nameMin;

  /// No description provided for @auth_roleBuyerTitle.
  ///
  /// In id, this message translates to:
  /// **'Daftar sebagai Pembeli'**
  String get auth_roleBuyerTitle;

  /// No description provided for @auth_roleBuyerDesc.
  ///
  /// In id, this message translates to:
  /// **'Saya ingin mencari dan membeli hasil pertanian langsung dari petani.'**
  String get auth_roleBuyerDesc;

  /// No description provided for @auth_roleFarmerTitle.
  ///
  /// In id, this message translates to:
  /// **'Daftar sebagai Petani'**
  String get auth_roleFarmerTitle;

  /// No description provided for @auth_roleFarmerDesc.
  ///
  /// In id, this message translates to:
  /// **'Saya ingin menawarkan hasil pertanian dan menjual komoditas kepada pembeli.'**
  String get auth_roleFarmerDesc;

  /// No description provided for @auth_passwordMinHint.
  ///
  /// In id, this message translates to:
  /// **'Minimal 8 karakter'**
  String get auth_passwordMinHint;

  /// No description provided for @auth_passwordMin.
  ///
  /// In id, this message translates to:
  /// **'Password minimal 8 karakter'**
  String get auth_passwordMin;

  /// No description provided for @auth_confirmPassword.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi password'**
  String get auth_confirmPassword;

  /// No description provided for @auth_confirmPasswordHint.
  ///
  /// In id, this message translates to:
  /// **'Ulangi password'**
  String get auth_confirmPasswordHint;

  /// No description provided for @auth_confirmPasswordRequired.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi password wajib diisi'**
  String get auth_confirmPasswordRequired;

  /// No description provided for @auth_passwordMismatch.
  ///
  /// In id, this message translates to:
  /// **'Password tidak sama'**
  String get auth_passwordMismatch;

  /// No description provided for @auth_createAccount.
  ///
  /// In id, this message translates to:
  /// **'Buat akun'**
  String get auth_createAccount;

  /// No description provided for @auth_accountCreated.
  ///
  /// In id, this message translates to:
  /// **'Akun berhasil dibuat. Silakan masuk.'**
  String get auth_accountCreated;

  /// No description provided for @auth_invalidResponse.
  ///
  /// In id, this message translates to:
  /// **'Respons login tidak valid. Silakan coba lagi.'**
  String get auth_invalidResponse;

  /// No description provided for @auth_roleUnknown.
  ///
  /// In id, this message translates to:
  /// **'Role akun tidak dikenali. Hubungi administrator.'**
  String get auth_roleUnknown;

  /// No description provided for @auth_googleWelcomeTitle.
  ///
  /// In id, this message translates to:
  /// **'Selamat datang di KompasDesa!'**
  String get auth_googleWelcomeTitle;

  /// No description provided for @auth_googleWelcomeSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Sebelum melanjutkan, pilih bagaimana kamu ingin menggunakan KompasDesa.'**
  String get auth_googleWelcomeSubtitle;

  /// No description provided for @auth_roleFarmer.
  ///
  /// In id, this message translates to:
  /// **'Petani'**
  String get auth_roleFarmer;

  /// No description provided for @auth_roleBuyer.
  ///
  /// In id, this message translates to:
  /// **'Pembeli'**
  String get auth_roleBuyer;

  /// No description provided for @auth_nameMinChars.
  ///
  /// In id, this message translates to:
  /// **'Nama minimal 3 karakter'**
  String get auth_nameMinChars;

  /// No description provided for @auth_continue.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan'**
  String get auth_continue;

  /// No description provided for @cart_title.
  ///
  /// In id, this message translates to:
  /// **'Keranjang'**
  String get cart_title;

  /// No description provided for @cart_empty.
  ///
  /// In id, this message translates to:
  /// **'Keranjang masih kosong'**
  String get cart_empty;

  /// No description provided for @cart_emptySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Cari produk lalu tambahkan ke keranjang.'**
  String get cart_emptySubtitle;

  /// No description provided for @cart_selectItems.
  ///
  /// In id, this message translates to:
  /// **'Pilih item untuk checkout'**
  String get cart_selectItems;

  /// No description provided for @cart_productsCount.
  ///
  /// In id, this message translates to:
  /// **'{count} produk'**
  String cart_productsCount(int count);

  /// No description provided for @cart_total.
  ///
  /// In id, this message translates to:
  /// **'Total: {total}'**
  String cart_total(String total);

  /// No description provided for @cart_createOrder.
  ///
  /// In id, this message translates to:
  /// **'Buat pesanan'**
  String get cart_createOrder;

  /// No description provided for @cart_itemRemoved.
  ///
  /// In id, this message translates to:
  /// **'Item dihapus'**
  String get cart_itemRemoved;

  /// No description provided for @cart_qtyUpdated.
  ///
  /// In id, this message translates to:
  /// **'Jumlah diperbarui'**
  String get cart_qtyUpdated;

  /// No description provided for @checkout_title.
  ///
  /// In id, this message translates to:
  /// **'Checkout'**
  String get checkout_title;

  /// No description provided for @checkout_shippingAddress.
  ///
  /// In id, this message translates to:
  /// **'Alamat pengiriman'**
  String get checkout_shippingAddress;

  /// No description provided for @checkout_addressHint.
  ///
  /// In id, this message translates to:
  /// **'Nama penerima, jalan, nomor rumah, kota'**
  String get checkout_addressHint;

  /// No description provided for @checkout_selectedProducts.
  ///
  /// In id, this message translates to:
  /// **'Produk dipilih ({count})'**
  String checkout_selectedProducts(int count);

  /// No description provided for @checkout_paymentMethod.
  ///
  /// In id, this message translates to:
  /// **'Metode pembayaran'**
  String get checkout_paymentMethod;

  /// No description provided for @checkout_midtrans.
  ///
  /// In id, this message translates to:
  /// **'Midtrans'**
  String get checkout_midtrans;

  /// No description provided for @checkout_midtransDesc.
  ///
  /// In id, this message translates to:
  /// **'Bayar via transfer, VA, atau kartu'**
  String get checkout_midtransDesc;

  /// No description provided for @checkout_subtotal.
  ///
  /// In id, this message translates to:
  /// **'Subtotal produk'**
  String get checkout_subtotal;

  /// No description provided for @checkout_serviceFee.
  ///
  /// In id, this message translates to:
  /// **'Biaya layanan KompasDesa (0,5%)'**
  String get checkout_serviceFee;

  /// No description provided for @checkout_shippingCost.
  ///
  /// In id, this message translates to:
  /// **'Biaya pengiriman'**
  String get checkout_shippingCost;

  /// No description provided for @checkout_shippingCalculated.
  ///
  /// In id, this message translates to:
  /// **'Dihitung penjual'**
  String get checkout_shippingCalculated;

  /// No description provided for @checkout_totalPayment.
  ///
  /// In id, this message translates to:
  /// **'Total pembayaran'**
  String get checkout_totalPayment;

  /// No description provided for @checkout_confirmOrder.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi pesanan'**
  String get checkout_confirmOrder;

  /// No description provided for @checkout_confirmTotal.
  ///
  /// In id, this message translates to:
  /// **'Total {total} akan diproses.'**
  String checkout_confirmTotal(String total);

  /// No description provided for @checkout_continuePay.
  ///
  /// In id, this message translates to:
  /// **'Lanjut bayar'**
  String get checkout_continuePay;

  /// No description provided for @checkout_createAndPay.
  ///
  /// In id, this message translates to:
  /// **'Buat pesanan & bayar'**
  String get checkout_createAndPay;

  /// No description provided for @checkout_addressMin.
  ///
  /// In id, this message translates to:
  /// **'Alamat pengiriman wajib diisi (min. 5 karakter)'**
  String get checkout_addressMin;

  /// No description provided for @checkout_orderCreated.
  ///
  /// In id, this message translates to:
  /// **'Pesanan berhasil dibuat'**
  String get checkout_orderCreated;

  /// No description provided for @checkout_feeNote.
  ///
  /// In id, this message translates to:
  /// **'Biaya layanan digunakan untuk operasional dan pengembangan platform KompasDesa.'**
  String get checkout_feeNote;

  /// No description provided for @checkout_productFallback.
  ///
  /// In id, this message translates to:
  /// **'Produk'**
  String get checkout_productFallback;

  /// No description provided for @checkout_shippingUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Ekspedisi belum tersedia. Pilih ambil sendiri.'**
  String get checkout_shippingUnavailable;

  /// No description provided for @checkout_selectMethod.
  ///
  /// In id, this message translates to:
  /// **'Pilih metode pengiriman'**
  String get checkout_selectMethod;

  /// No description provided for @checkout_selectService.
  ///
  /// In id, this message translates to:
  /// **'Pilih layanan pengiriman'**
  String get checkout_selectService;

  /// No description provided for @checkout_serviceUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Layanan pengiriman belum tersedia'**
  String get checkout_serviceUnavailable;

  /// No description provided for @checkout_weightUnknown.
  ///
  /// In id, this message translates to:
  /// **'Berat produk belum diisi petani'**
  String get checkout_weightUnknown;

  /// No description provided for @checkout_cityHint.
  ///
  /// In id, this message translates to:
  /// **'Kota tujuan'**
  String get checkout_cityHint;

  /// No description provided for @payment_title.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran'**
  String get payment_title;

  /// No description provided for @payment_summary.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan pesanan'**
  String get payment_summary;

  /// No description provided for @payment_orderNumber.
  ///
  /// In id, this message translates to:
  /// **'Nomor transaksi'**
  String get payment_orderNumber;

  /// No description provided for @payment_total.
  ///
  /// In id, this message translates to:
  /// **'Total pembayaran'**
  String get payment_total;

  /// No description provided for @payment_poweredBy.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran diproses aman melalui Midtrans'**
  String get payment_poweredBy;

  /// No description provided for @payment_loading.
  ///
  /// In id, this message translates to:
  /// **'Memuat halaman pembayaran...'**
  String get payment_loading;

  /// No description provided for @payment_loadError.
  ///
  /// In id, this message translates to:
  /// **'Gagal memuat pembayaran'**
  String get payment_loadError;

  /// No description provided for @payment_retry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get payment_retry;

  /// No description provided for @payment_checkStatus.
  ///
  /// In id, this message translates to:
  /// **'Cek status pembayaran'**
  String get payment_checkStatus;

  /// No description provided for @payment_pending.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran sedang menunggu penyelesaian.'**
  String get payment_pending;

  /// No description provided for @payment_success.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran berhasil dikonfirmasi.'**
  String get payment_success;

  /// No description provided for @payment_failed.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran gagal atau dibatalkan.'**
  String get payment_failed;

  /// No description provided for @payment_expired.
  ///
  /// In id, this message translates to:
  /// **'Pembayaran kedaluwarsa.'**
  String get payment_expired;

  /// No description provided for @payment_backToOrder.
  ///
  /// In id, this message translates to:
  /// **'Kembali ke pesanan'**
  String get payment_backToOrder;

  /// No description provided for @payment_payNow.
  ///
  /// In id, this message translates to:
  /// **'Bayar sekarang'**
  String get payment_payNow;

  /// No description provided for @payment_continue.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan pembayaran'**
  String get payment_continue;

  /// No description provided for @order_title.
  ///
  /// In id, this message translates to:
  /// **'Pesanan #{id}'**
  String order_title(String id);

  /// No description provided for @order_detail.
  ///
  /// In id, this message translates to:
  /// **'Detail pesanan'**
  String get order_detail;

  /// No description provided for @order_myOrders.
  ///
  /// In id, this message translates to:
  /// **'Pesanan saya'**
  String get order_myOrders;

  /// No description provided for @order_empty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pesanan'**
  String get order_empty;

  /// No description provided for @order_emptySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pesanan yang dibuat akan muncul di sini.'**
  String get order_emptySubtitle;

  /// No description provided for @order_items.
  ///
  /// In id, this message translates to:
  /// **'Produk dipesan'**
  String get order_items;

  /// No description provided for @order_total.
  ///
  /// In id, this message translates to:
  /// **'Total'**
  String get order_total;

  /// No description provided for @order_address.
  ///
  /// In id, this message translates to:
  /// **'Alamat / metode penerimaan'**
  String get order_address;

  /// No description provided for @order_timeline.
  ///
  /// In id, this message translates to:
  /// **'Perkembangan pesanan'**
  String get order_timeline;

  /// No description provided for @order_cancelled.
  ///
  /// In id, this message translates to:
  /// **'Pesanan dibatalkan'**
  String get order_cancelled;

  /// No description provided for @order_cancel.
  ///
  /// In id, this message translates to:
  /// **'Batalkan pesanan'**
  String get order_cancel;

  /// No description provided for @order_cancelConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Batalkan pesanan?'**
  String get order_cancelConfirmTitle;

  /// No description provided for @order_cancelConfirmMsg.
  ///
  /// In id, this message translates to:
  /// **'Stok produk akan dikembalikan.'**
  String get order_cancelConfirmMsg;

  /// No description provided for @order_cancelSuccess.
  ///
  /// In id, this message translates to:
  /// **'Pesanan dibatalkan'**
  String get order_cancelSuccess;

  /// No description provided for @order_statusUpdated.
  ///
  /// In id, this message translates to:
  /// **'Status diperbarui'**
  String get order_statusUpdated;

  /// No description provided for @order_payNow.
  ///
  /// In id, this message translates to:
  /// **'Bayar sekarang'**
  String get order_payNow;

  /// No description provided for @order_review.
  ///
  /// In id, this message translates to:
  /// **'Beri ulasan'**
  String get order_review;

  /// No description provided for @order_reviewThanks.
  ///
  /// In id, this message translates to:
  /// **'Terima kasih atas ulasan Anda'**
  String get order_reviewThanks;

  /// No description provided for @order_farmer.
  ///
  /// In id, this message translates to:
  /// **'Petani: {name}'**
  String order_farmer(String name);

  /// No description provided for @order_buyer.
  ///
  /// In id, this message translates to:
  /// **'Pembeli: {name}'**
  String order_buyer(String name);

  /// No description provided for @order_from.
  ///
  /// In id, this message translates to:
  /// **'Dari {name}'**
  String order_from(String name);

  /// No description provided for @order_itemsCount.
  ///
  /// In id, this message translates to:
  /// **'{count} item • {total}'**
  String order_itemsCount(String count, String total);

  /// No description provided for @order_status_pending.
  ///
  /// In id, this message translates to:
  /// **'Menunggu'**
  String get order_status_pending;

  /// No description provided for @order_status_confirmed.
  ///
  /// In id, this message translates to:
  /// **'Dikonfirmasi'**
  String get order_status_confirmed;

  /// No description provided for @order_status_processing.
  ///
  /// In id, this message translates to:
  /// **'Diproses'**
  String get order_status_processing;

  /// No description provided for @order_status_shipped.
  ///
  /// In id, this message translates to:
  /// **'Dikirim'**
  String get order_status_shipped;

  /// No description provided for @order_status_completed.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get order_status_completed;

  /// No description provided for @order_status_cancelled.
  ///
  /// In id, this message translates to:
  /// **'Dibatalkan'**
  String get order_status_cancelled;

  /// No description provided for @shipping_title.
  ///
  /// In id, this message translates to:
  /// **'Metode pengiriman'**
  String get shipping_title;

  /// No description provided for @shipping_selfPickup.
  ///
  /// In id, this message translates to:
  /// **'Ambil sendiri'**
  String get shipping_selfPickup;

  /// No description provided for @shipping_selfPickupDesc.
  ///
  /// In id, this message translates to:
  /// **'Ambil pesanan langsung di lokasi petani.'**
  String get shipping_selfPickupDesc;

  /// No description provided for @shipping_expedition.
  ///
  /// In id, this message translates to:
  /// **'Kirim via ekspedisi'**
  String get shipping_expedition;

  /// No description provided for @shipping_expeditionDesc.
  ///
  /// In id, this message translates to:
  /// **'Pesanan dikirim ke alamat pembeli.'**
  String get shipping_expeditionDesc;

  /// No description provided for @shipping_pickupAddress.
  ///
  /// In id, this message translates to:
  /// **'Alamat pengambilan'**
  String get shipping_pickupAddress;

  /// No description provided for @shipping_noPickupAddress.
  ///
  /// In id, this message translates to:
  /// **'Petani belum melengkapi alamat pengambilan.'**
  String get shipping_noPickupAddress;

  /// No description provided for @shipping_selectService.
  ///
  /// In id, this message translates to:
  /// **'Pilih layanan pengiriman'**
  String get shipping_selectService;

  /// No description provided for @shipping_noService.
  ///
  /// In id, this message translates to:
  /// **'Layanan pengiriman belum tersedia. Periksa konfigurasi provider.'**
  String get shipping_noService;

  /// No description provided for @shipping_weight.
  ///
  /// In id, this message translates to:
  /// **'Berat total'**
  String get shipping_weight;

  /// No description provided for @shipping_eta.
  ///
  /// In id, this message translates to:
  /// **'Estimasi'**
  String get shipping_eta;

  /// No description provided for @shipping_costLabel.
  ///
  /// In id, this message translates to:
  /// **'Ongkos kirim'**
  String get shipping_costLabel;

  /// No description provided for @shipping_free.
  ///
  /// In id, this message translates to:
  /// **'Gratis (ambil sendiri)'**
  String get shipping_free;

  /// No description provided for @profile_title.
  ///
  /// In id, this message translates to:
  /// **'Profil'**
  String get profile_title;

  /// No description provided for @profile_edit.
  ///
  /// In id, this message translates to:
  /// **'Ubah'**
  String get profile_edit;

  /// No description provided for @profile_editTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah profil'**
  String get profile_editTitle;

  /// No description provided for @profile_orderSummary.
  ///
  /// In id, this message translates to:
  /// **'Pesanan Saya'**
  String get profile_orderSummary;

  /// No description provided for @profile_viewAll.
  ///
  /// In id, this message translates to:
  /// **'Lihat semua'**
  String get profile_viewAll;

  /// No description provided for @profile_allOrders.
  ///
  /// In id, this message translates to:
  /// **'Semua pesanan'**
  String get profile_allOrders;

  /// No description provided for @profile_dataDiri.
  ///
  /// In id, this message translates to:
  /// **'Data diri'**
  String get profile_dataDiri;

  /// No description provided for @profile_mainAddress.
  ///
  /// In id, this message translates to:
  /// **'Alamat utama'**
  String get profile_mainAddress;

  /// No description provided for @profile_language.
  ///
  /// In id, this message translates to:
  /// **'Bahasa aplikasi'**
  String get profile_language;

  /// No description provided for @profile_notifications.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi'**
  String get profile_notifications;

  /// No description provided for @profile_noAddress.
  ///
  /// In id, this message translates to:
  /// **'Belum diisi'**
  String get profile_noAddress;

  /// No description provided for @profile_save.
  ///
  /// In id, this message translates to:
  /// **'Simpan profil'**
  String get profile_save;

  /// No description provided for @profile_saved.
  ///
  /// In id, this message translates to:
  /// **'Profil diperbarui'**
  String get profile_saved;

  /// No description provided for @profile_photoUpdated.
  ///
  /// In id, this message translates to:
  /// **'Foto diperbarui'**
  String get profile_photoUpdated;

  /// No description provided for @profile_logout.
  ///
  /// In id, this message translates to:
  /// **'Keluar akun'**
  String get profile_logout;

  /// No description provided for @profile_logoutTitle.
  ///
  /// In id, this message translates to:
  /// **'Keluar akun?'**
  String get profile_logoutTitle;

  /// No description provided for @profile_logoutMsg.
  ///
  /// In id, this message translates to:
  /// **'Anda perlu masuk kembali untuk melanjutkan.'**
  String get profile_logoutMsg;

  /// No description provided for @profile_logoutConfirm.
  ///
  /// In id, this message translates to:
  /// **'Keluar'**
  String get profile_logoutConfirm;

  /// No description provided for @profile_name.
  ///
  /// In id, this message translates to:
  /// **'Nama'**
  String get profile_name;

  /// No description provided for @profile_phone.
  ///
  /// In id, this message translates to:
  /// **'No. HP'**
  String get profile_phone;

  /// No description provided for @profile_address.
  ///
  /// In id, this message translates to:
  /// **'Alamat'**
  String get profile_address;

  /// No description provided for @profile_myOrders.
  ///
  /// In id, this message translates to:
  /// **'Pesanan saya'**
  String get profile_myOrders;

  /// No description provided for @profile_negotiations.
  ///
  /// In id, this message translates to:
  /// **'Negosiasi'**
  String get profile_negotiations;

  /// No description provided for @profile_chats.
  ///
  /// In id, this message translates to:
  /// **'Percakapan'**
  String get profile_chats;

  /// No description provided for @farmer_storeProfile.
  ///
  /// In id, this message translates to:
  /// **'Profil toko'**
  String get farmer_storeProfile;

  /// No description provided for @farmer_verified.
  ///
  /// In id, this message translates to:
  /// **'Terverifikasi'**
  String get farmer_verified;

  /// No description provided for @farmer_totalProducts.
  ///
  /// In id, this message translates to:
  /// **'Total produk'**
  String get farmer_totalProducts;

  /// No description provided for @farmer_availableProducts.
  ///
  /// In id, this message translates to:
  /// **'Tersedia'**
  String get farmer_availableProducts;

  /// No description provided for @farmer_ordersIn.
  ///
  /// In id, this message translates to:
  /// **'Pesanan masuk'**
  String get farmer_ordersIn;

  /// No description provided for @farmer_activity.
  ///
  /// In id, this message translates to:
  /// **'Aktivitas petani'**
  String get farmer_activity;

  /// No description provided for @farmer_pickupAddress.
  ///
  /// In id, this message translates to:
  /// **'Alamat pengambilan'**
  String get farmer_pickupAddress;

  /// No description provided for @farmer_savePickup.
  ///
  /// In id, this message translates to:
  /// **'Simpan alamat pengambilan'**
  String get farmer_savePickup;

  /// No description provided for @farmer_pickupSaved.
  ///
  /// In id, this message translates to:
  /// **'Alamat pengambilan disimpan'**
  String get farmer_pickupSaved;

  /// No description provided for @farmer_pickupRequired.
  ///
  /// In id, this message translates to:
  /// **'Alamat, kota, dan ID kota pengiriman wajib diisi'**
  String get farmer_pickupRequired;

  /// No description provided for @farmer_storeName.
  ///
  /// In id, this message translates to:
  /// **'Nama toko'**
  String get farmer_storeName;

  /// No description provided for @farmer_location.
  ///
  /// In id, this message translates to:
  /// **'Lokasi'**
  String get farmer_location;

  /// No description provided for @farmer_storeDesc.
  ///
  /// In id, this message translates to:
  /// **'Deskripsi toko'**
  String get farmer_storeDesc;

  /// No description provided for @farmer_saveStore.
  ///
  /// In id, this message translates to:
  /// **'Simpan profil toko'**
  String get farmer_saveStore;

  /// No description provided for @farmer_storeSaved.
  ///
  /// In id, this message translates to:
  /// **'Profil toko disimpan'**
  String get farmer_storeSaved;

  /// No description provided for @farmer_harvestSchedule.
  ///
  /// In id, this message translates to:
  /// **'Jadwal panen'**
  String get farmer_harvestSchedule;

  /// No description provided for @farmer_products.
  ///
  /// In id, this message translates to:
  /// **'Produk'**
  String get farmer_products;

  /// No description provided for @farmer_reviews.
  ///
  /// In id, this message translates to:
  /// **'Ulasan'**
  String get farmer_reviews;

  /// No description provided for @farmer_noReviews.
  ///
  /// In id, this message translates to:
  /// **'Belum ada ulasan.'**
  String get farmer_noReviews;

  /// No description provided for @farmer_noProducts.
  ///
  /// In id, this message translates to:
  /// **'Belum ada produk'**
  String get farmer_noProducts;

  /// No description provided for @product_detail.
  ///
  /// In id, this message translates to:
  /// **'Detail komoditas'**
  String get product_detail;

  /// No description provided for @product_addToCart.
  ///
  /// In id, this message translates to:
  /// **'Tambah ke keranjang'**
  String get product_addToCart;

  /// No description provided for @product_addedToCart.
  ///
  /// In id, this message translates to:
  /// **'Masuk keranjang'**
  String get product_addedToCart;

  /// No description provided for @product_stock.
  ///
  /// In id, this message translates to:
  /// **'Stok {stock} {unit}'**
  String product_stock(String stock, String unit);

  /// No description provided for @product_qty.
  ///
  /// In id, this message translates to:
  /// **'Jumlah ({unit})'**
  String product_qty(String unit);

  /// No description provided for @product_qtyMin.
  ///
  /// In id, this message translates to:
  /// **'Jumlah minimal 1'**
  String get product_qtyMin;

  /// No description provided for @product_negotiate.
  ///
  /// In id, this message translates to:
  /// **'Ajukan negosiasi harga'**
  String get product_negotiate;

  /// No description provided for @product_offerPrice.
  ///
  /// In id, this message translates to:
  /// **'Harga penawaran per satuan'**
  String get product_offerPrice;

  /// No description provided for @product_messageOptional.
  ///
  /// In id, this message translates to:
  /// **'Pesan (opsional)'**
  String get product_messageOptional;

  /// No description provided for @product_sendOffer.
  ///
  /// In id, this message translates to:
  /// **'Kirim penawaran'**
  String get product_sendOffer;

  /// No description provided for @product_offerSent.
  ///
  /// In id, this message translates to:
  /// **'Penawaran terkirim'**
  String get product_offerSent;

  /// No description provided for @product_viewStore.
  ///
  /// In id, this message translates to:
  /// **'Lihat toko'**
  String get product_viewStore;

  /// No description provided for @product_chat.
  ///
  /// In id, this message translates to:
  /// **'Chat'**
  String get product_chat;

  /// No description provided for @product_reviews.
  ///
  /// In id, this message translates to:
  /// **'Ulasan ({count})'**
  String product_reviews(int count);

  /// No description provided for @product_noReviews.
  ///
  /// In id, this message translates to:
  /// **'Belum ada ulasan.'**
  String get product_noReviews;

  /// No description provided for @product_noDescription.
  ///
  /// In id, this message translates to:
  /// **'Belum ada deskripsi.'**
  String get product_noDescription;

  /// No description provided for @status_pending.
  ///
  /// In id, this message translates to:
  /// **'Menunggu'**
  String get status_pending;

  /// No description provided for @status_confirmed.
  ///
  /// In id, this message translates to:
  /// **'Dikonfirmasi'**
  String get status_confirmed;

  /// No description provided for @status_processing.
  ///
  /// In id, this message translates to:
  /// **'Diproses'**
  String get status_processing;

  /// No description provided for @status_shipped.
  ///
  /// In id, this message translates to:
  /// **'Dikirim'**
  String get status_shipped;

  /// No description provided for @status_completed.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get status_completed;

  /// No description provided for @status_cancelled.
  ///
  /// In id, this message translates to:
  /// **'Dibatalkan'**
  String get status_cancelled;

  /// No description provided for @status_ready.
  ///
  /// In id, this message translates to:
  /// **'Tersedia'**
  String get status_ready;

  /// No description provided for @status_sold_out.
  ///
  /// In id, this message translates to:
  /// **'Stok habis'**
  String get status_sold_out;

  /// No description provided for @status_accepted.
  ///
  /// In id, this message translates to:
  /// **'Disetujui'**
  String get status_accepted;

  /// No description provided for @status_rejected.
  ///
  /// In id, this message translates to:
  /// **'Ditolak'**
  String get status_rejected;

  /// No description provided for @status_superseded.
  ///
  /// In id, this message translates to:
  /// **'Diganti'**
  String get status_superseded;

  /// No description provided for @status_paid.
  ///
  /// In id, this message translates to:
  /// **'Lunas'**
  String get status_paid;

  /// No description provided for @status_failed.
  ///
  /// In id, this message translates to:
  /// **'Gagal'**
  String get status_failed;

  /// No description provided for @status_refunded.
  ///
  /// In id, this message translates to:
  /// **'Dikembalikan'**
  String get status_refunded;

  /// No description provided for @status_planned.
  ///
  /// In id, this message translates to:
  /// **'Direncanakan'**
  String get status_planned;

  /// No description provided for @status_harvested.
  ///
  /// In id, this message translates to:
  /// **'Dipanen'**
  String get status_harvested;

  /// No description provided for @status_expired.
  ///
  /// In id, this message translates to:
  /// **'Kedaluwarsa'**
  String get status_expired;

  /// No description provided for @error_generic.
  ///
  /// In id, this message translates to:
  /// **'Permintaan gagal. Silakan coba lagi.'**
  String get error_generic;

  /// No description provided for @error_network.
  ///
  /// In id, this message translates to:
  /// **'Koneksi ke server gagal. Periksa jaringan Anda.'**
  String get error_network;

  /// No description provided for @error_timeout.
  ///
  /// In id, this message translates to:
  /// **'Server tidak merespons. Coba lagi nanti.'**
  String get error_timeout;

  /// No description provided for @error_session.
  ///
  /// In id, this message translates to:
  /// **'Session berakhir. Silakan masuk kembali.'**
  String get error_session;

  /// No description provided for @notif_title.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi'**
  String get notif_title;

  /// No description provided for @notif_markAllRead.
  ///
  /// In id, this message translates to:
  /// **'Tandai semua dibaca'**
  String get notif_markAllRead;

  /// No description provided for @notif_markedAllRead.
  ///
  /// In id, this message translates to:
  /// **'Semua notifikasi ditandai sudah dibaca'**
  String get notif_markedAllRead;

  /// No description provided for @notif_filterNegotiation.
  ///
  /// In id, this message translates to:
  /// **'Negosiasi'**
  String get notif_filterNegotiation;

  /// No description provided for @notif_filterChat.
  ///
  /// In id, this message translates to:
  /// **'Pesan'**
  String get notif_filterChat;

  /// No description provided for @notif_filterSystem.
  ///
  /// In id, this message translates to:
  /// **'Sistem'**
  String get notif_filterSystem;

  /// No description provided for @notif_empty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada notifikasi'**
  String get notif_empty;

  /// No description provided for @notif_emptySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi pesanan, pesan, dan penawaran akan muncul di sini.'**
  String get notif_emptySubtitle;

  /// No description provided for @auth_continueWithGoogle.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan dengan Google'**
  String get auth_continueWithGoogle;

  /// No description provided for @auth_orContinue.
  ///
  /// In id, this message translates to:
  /// **'Atau lanjutkan dengan'**
  String get auth_orContinue;

  /// No description provided for @google_notConfigured.
  ///
  /// In id, this message translates to:
  /// **'Google Sign-In belum dikonfigurasi. Set GOOGLE_SERVER_CLIENT_ID saat build.'**
  String get google_notConfigured;

  /// No description provided for @google_cancelled.
  ///
  /// In id, this message translates to:
  /// **'Login Google dibatalkan.'**
  String get google_cancelled;

  /// No description provided for @google_tokenMissing.
  ///
  /// In id, this message translates to:
  /// **'Token Google tidak diterima. Coba lagi.'**
  String get google_tokenMissing;

  /// No description provided for @google_clerkError.
  ///
  /// In id, this message translates to:
  /// **'Autentikasi Google gagal. Coba lagi.'**
  String get google_clerkError;

  /// No description provided for @google_noSession.
  ///
  /// In id, this message translates to:
  /// **'Sesi Clerk tidak aktif. Coba lagi.'**
  String get google_noSession;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
