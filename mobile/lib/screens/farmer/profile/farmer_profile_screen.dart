import 'package:clerk_flutter/clerk_flutter.dart' as clerk;
import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../core/locale_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/shared/notification_button.dart';
import '../../shared/chat/chats_screen.dart';
import '../../shared/notifications_screen.dart';
import '../../shared/onboarding_screen.dart';
import '../harvest/harvest_calendar_screen.dart';
import '../orders/farmer_orders_screen.dart';
import '../products/farmer_products_screen.dart';

class FarmerProfileScreen extends StatefulWidget {
  const FarmerProfileScreen({super.key});
  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<FarmerProfileScreen> {
  late Future<Map<String, dynamic>> _future = _load();
  final _storeName = TextEditingController();
  final _location = TextEditingController();
  final _description = TextEditingController();
  final _pickupAddress = TextEditingController();
  final _pickupCity = TextEditingController();
  int? _farmerId;
  bool _savingPickup = false;

  Future<Map<String, dynamic>> _load() async {
    final user = await Api.savedUser ?? <String, dynamic>{};
    final id = int.tryParse('${user['id']}');
    _farmerId = id;
    if (id == null) {
      return {
        'farmer': user,
        'store': <String, dynamic>{},
        'dash': <String, dynamic>{},
      };
    }
    final results = await Future.wait<dynamic>([
      Api.farmerProfile(id),
      Api.farmerDashboard().catchError((_) => <String, dynamic>{}),
      Api.pickupAddress().catchError((_) => <String, dynamic>{}),
    ]);
    final profile = Map<String, dynamic>.from(results[0]);
    final farmer = Map<String, dynamic>.from(profile['farmer']);
    final store = Map<String, dynamic>.from(profile['farmerProfile']);
    final dash = Map<String, dynamic>.from(results[1]);
    final pickup = Map<String, dynamic>.from(results[2]);
    final address = Map<String, dynamic>.from(pickup['address'] ?? {});
    _pickupAddress.text = '${address['alamat_lengkap'] ?? ''}';
    _pickupCity.text = '${address['kota'] ?? ''}';
    // _originId dihapus karena RajaOngkir tidak digunakan lagi.
    // Alamat pickup disimpan dalam _pickupAddress dan _pickupCity.
    _storeName.text = '${store['nama_toko'] ?? farmer['nama'] ?? ''}';
    _location.text = '${store['lokasi'] ?? ''}';
    _description.text = '${store['bio'] ?? store['deskripsi'] ?? ''}';
    return {'farmer': farmer, 'store': store, 'dash': dash};
  }

  @override
  void dispose() {
    _storeName.dispose();
    _location.dispose();
    _description.dispose();
    _pickupAddress.dispose();
    _pickupCity.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  Future<void> _save() async {
    final id = _farmerId;
    final l10n = AppLocalizations.of(context);
    if (id == null) return;
    final ok = await runAction(
      context,
      () => Api.updateFarmerProfile(id, {
        'nama_toko': _storeName.text.trim(),
        'lokasi': _location.text.trim(),
        'deskripsi': _description.text.trim(),
      }),
      success: l10n.farmer_storeSaved,
    );
    if (ok) _reload();
  }

  Future<void> _changePhoto() async {
    final base64 = await pickImageBase64(context);
    if (base64 == null || !mounted) return;
    final ok = await runAction(
      context,
      () => Api.uploadProfilePhoto(base64),
      success: AppLocalizations.of(context).profile_photoUpdated,
    );
    if (ok) _reload();
  }

  Future<void> _savePickup() async {
    final l10n = AppLocalizations.of(context);
    if (_pickupAddress.text.trim().length < 5 ||
        _pickupCity.text.trim().length < 2) {
      if (mounted) {
        showMessage(context, l10n.farmer_pickupRequired, error: true);
      }
      return;
    }
    setState(() => _savingPickup = true);
    try {
      await Api.savePickupAddress({
        'alamat_lengkap': _pickupAddress.text.trim(),
        'kota': _pickupCity.text.trim(),
      });
      if (mounted) showMessage(context, l10n.farmer_pickupSaved);
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _savingPickup = false);
    }
  }

  Future<void> _changeLanguage() async {
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(l10n.profile_language),
              subtitle: const Text('Indonesia'),
              trailing:
                  LocaleController.instance.locale.value.languageCode == 'id'
                  ? const Icon(Icons.check, color: AppTheme.primary)
                  : null,
              onTap: () async {
                await LocaleController.instance.setLocale(const Locale('id'));
                if (context.mounted) Navigator.pop(context);
              },
            ),
            ListTile(
              title: Text(l10n.profile_language),
              subtitle: const Text('English'),
              trailing:
                  LocaleController.instance.locale.value.languageCode == 'en'
                  ? const Icon(Icons.check, color: AppTheme.primary)
                  : null,
              onTap: () async {
                await LocaleController.instance.setLocale(const Locale('en'));
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _logout() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirm(
      context,
      title: l10n.profile_logoutTitle,
      message: l10n.profile_logoutMsg,
      confirmLabel: l10n.profile_logoutConfirm,
      danger: true,
    );
    if (!confirmed) return;
    await Api.clearLocalSession();
    try {
      if (const String.fromEnvironment('CLERK_PUBLISHABLE_KEY').isNotEmpty &&
          mounted) {
        await clerk.ClerkAuth.of(context).signOut();
      }
    } catch (_) {}
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const FarmerMenuButton(),
        title: Text(l10n.farmer_storeProfile),
        actions: const [NotificationButton()],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }
          final farmer = Map<String, dynamic>.from(snapshot.data!['farmer']);
          final store = Map<String, dynamic>.from(snapshot.data!['store']);
          final dash = Map<String, dynamic>.from(snapshot.data!['dash'] ?? {});
          final name = '${farmer['nama'] ?? 'Petani'}';
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _header(l10n, farmer, store, name),
                const SizedBox(height: 14),
                _stats(l10n, dash),
                const SizedBox(height: 14),
                _activity(l10n),
                const SizedBox(height: 14),
                _storeForm(l10n),
                const SizedBox(height: 14),
                _pickupForm(l10n),
                const SizedBox(height: 14),
                _settings(l10n),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.profile_logout),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFC0392B),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _header(
    AppLocalizations l10n,
    Map<String, dynamic> farmer,
    Map<String, dynamic> store,
    String name,
  ) {
    final verified = store['verified'] == true;
    final location = '${store['lokasi'] ?? farmer['alamat'] ?? ''}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: _changePhoto,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  UserAvatar(
                    imageUrl: farmer['profile_image']?.toString(),
                    name: name,
                    radius: 30,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.camera_alt_outlined,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (verified) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified,
                                size: 11,
                                color: AppTheme.primary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                l10n.farmer_verified,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${farmer['email'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  if ('${farmer['no_hp'] ?? ''}'.isNotEmpty)
                    Text(
                      '${farmer['no_hp']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  if (location.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            location,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stats(AppLocalizations l10n, Map<String, dynamic> dash) {
    final items = [
      (l10n.farmer_totalProducts, angka(dash['total_products'] ?? 0)),
      (l10n.farmer_availableProducts, angka(dash['available_products'] ?? 0)),
      (l10n.farmer_ordersIn, angka(dash['total_orders'] ?? 0)),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: items
              .map(
                (item) => Expanded(
                  child: Column(
                    children: [
                      Text(
                        item.$2,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.$1,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _activity(AppLocalizations l10n) {
    final items = [
      (
        l10n.farmer_products,
        Icons.inventory_2_outlined,
        () => const FarmerProductsScreen(),
      ),
      (
        l10n.farmer_ordersIn,
        Icons.receipt_long_outlined,
        () => const FarmerOrdersScreen(),
      ),
      (
        l10n.farmer_harvestSchedule,
        Icons.event_note_outlined,
        () => const HarvestCalendarScreen(),
      ),
      (
        l10n.profile_chats,
        Icons.chat_bubble_outline,
        () => const ChatsScreen(),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            l10n.farmer_activity,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
        Row(
          children: items.map((item) {
            return Expanded(
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => item.$3()),
                ),
                borderRadius: AppTheme.cardRadius,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(item.$2, color: AppTheme.primary, size: 21),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.$1,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _storeForm(AppLocalizations l10n) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.farmer_storeProfile,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _storeName,
              decoration: InputDecoration(labelText: l10n.farmer_storeName),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _location,
              decoration: InputDecoration(labelText: l10n.farmer_location),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.farmer_storeDesc),
            ),
            const SizedBox(height: 14),
            FilledButton(onPressed: _save, child: Text(l10n.farmer_saveStore)),
          ],
        ),
      ),
    );
  }

  Widget _pickupForm(AppLocalizations l10n) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.farmer_pickupAddress,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pickupAddress,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Alamat lengkap'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pickupCity,
              decoration: const InputDecoration(labelText: 'Kota'),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _savingPickup ? null : _savePickup,
              child: Text(
                _savingPickup ? l10n.common_processing : l10n.farmer_savePickup,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _settings(AppLocalizations l10n) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(
              Icons.language_outlined,
              color: AppTheme.primary,
            ),
            title: Text(l10n.profile_language),
            subtitle: Text(
              LocaleController.instance.locale.value.languageCode == 'en'
                  ? 'English'
                  : 'Indonesia',
            ),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: _changeLanguage,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.notifications_none_outlined,
              color: AppTheme.primary,
            ),
            title: Text(l10n.profile_notifications),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
