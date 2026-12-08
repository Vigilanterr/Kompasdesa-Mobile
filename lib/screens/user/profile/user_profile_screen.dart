import 'package:clerk_flutter/clerk_flutter.dart' as clerk;
import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../core/locale_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../../shared/chat/chats_screen.dart';
import '../../shared/negotiation/negotiations_screen.dart';
import '../../shared/notifications_screen.dart';
import '../../shared/onboarding_screen.dart';
import '../cart/cart_screen.dart';
import '../orders/user_orders_screen.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});
  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late Future<Map<String, dynamic>> _future = _load();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();

  Future<Map<String, dynamic>> _load() async {
    final results = await Future.wait<dynamic>([
      Api.profile().catchError((_) => <String, dynamic>{}),
      Api.orders().catchError((_) => <dynamic>[]),
    ]);
    final user = Map<String, dynamic>.from(results[0]);
    final orders = List<dynamic>.from(results[1]);
    if (mounted) {
      setState(() {
        _name.text = '${user['nama'] ?? ''}';
        _phone.text = '${user['no_hp'] ?? ''}';
        _address.text = '${user['alamat'] ?? ''}';
      });
    }
    return {'user': user, 'orders': orders};
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  Future<void> _openEdit() async {
    final l10n = AppLocalizations.of(context);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.profile_editTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: l10n.profile_name),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: l10n.profile_phone),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _address,
              maxLines: 2,
              decoration: InputDecoration(labelText: l10n.profile_mainAddress),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () async {
                final ok = await runAction(
                  context,
                  () => Api.updateProfile({
                    'nama': _name.text.trim(),
                    'no_hp': _phone.text.trim(),
                    'alamat': _address.text.trim(),
                  }),
                  success: l10n.profile_saved,
                );
                if (ok && context.mounted) Navigator.pop(context, true);
              },
              child: Text(l10n.profile_save),
            ),
          ],
        ),
      ),
    );
    if (saved == true) _reload();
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
              trailing: LocaleController.instance.locale.value.languageCode == 'id'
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
              trailing: LocaleController.instance.locale.value.languageCode == 'en'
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
      if (const String.fromEnvironment('CLERK_PUBLISHABLE_KEY').isNotEmpty) {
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
        title: Text(l10n.nav_profile),
        actions: [
          CartIconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            ),
          ),
          const NotificationButton(),
        ],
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
          final user = Map<String, dynamic>.from(snapshot.data!['user']);
          final orders = List<dynamic>.from(snapshot.data!['orders']);
          final name = '${user['nama'] ?? 'Pembeli'}';
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _header(l10n, user, name),
                const SizedBox(height: 14),
                _orderSummary(l10n, orders),
                const SizedBox(height: 14),
                _activity(l10n),
                const SizedBox(height: 14),
                _settings(l10n, user),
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
    Map<String, dynamic> user,
    String name,
  ) {
    final email = '${user['email'] ?? ''}';
    final phone = '${user['no_hp'] ?? ''}';
    final colChildren = <Widget>[
      Text(
        name,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
    ];
    if (email.isNotEmpty) {
      colChildren.add(const SizedBox(height: 3));
      colChildren.add(
        Text(
          email,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      );
    }
    if (phone.isNotEmpty) {
      colChildren.add(const SizedBox(height: 3));
      colChildren.add(
        Text(
          phone,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      );
    }
    colChildren.add(const SizedBox(height: 6));
    colChildren.add(
      InkWell(
        onTap: _openEdit,
        borderRadius: AppTheme.radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.edit_outlined,
                size: 14,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 4),
              Text(
                l10n.profile_edit,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                UserAvatar(
                  imageUrl: user['profile_image']?.toString(),
                  name: name,
                  radius: 30,
                ),
                GestureDetector(
                  onTap: _changePhoto,
                  child: const CircleAvatar(
                    radius: 13,
                    backgroundColor: AppTheme.primary,
                    child: Icon(
                      Icons.camera_alt,
                      size: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: colChildren,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _orderSummary(AppLocalizations l10n, List<dynamic> orders) {
    final statuses = [
      ('pending', Icons.schedule_outlined, l10n.order_status_pending),
      ('processing', Icons.inventory_2_outlined, l10n.order_status_processing),
      ('shipped', Icons.local_shipping_outlined, l10n.order_status_shipped),
      ('completed', Icons.check_circle_outline, l10n.order_status_completed),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.profile_orderSummary,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const UserOrdersScreen()),
                  ),
                  child: Text(l10n.profile_viewAll),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: statuses.map((s) {
                final count = orders
                    .where((o) => o['status']?.toString() == s.$1)
                    .length;
                return Expanded(
                  child: InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserOrdersScreen(initialFilter: s.$1),
                      ),
                    ),
                    borderRadius: AppTheme.radius,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          Badge(
                            isLabelVisible: count > 0,
                            label: Text('$count'),
                            child: Icon(
                              s.$2,
                              size: 24,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.$3,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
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
        ),
      ),
    );
  }

  Widget _activity(AppLocalizations l10n) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(
              Icons.receipt_long_outlined,
              color: AppTheme.primary,
            ),
            title: Text(l10n.profile_allOrders),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UserOrdersScreen()),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.handshake_outlined,
              color: AppTheme.primary,
            ),
            title: Text(l10n.profile_negotiations),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NegotiationsScreen()),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.chat_bubble_outline,
              color: AppTheme.primary,
            ),
            title: Text(l10n.profile_chats),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatsScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _settings(AppLocalizations l10n, Map<String, dynamic> user) {
    final savedAddresses = _getSavedAddresses(user);
    final hasAddress = savedAddresses.isNotEmpty || _address.text.isNotEmpty;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline, color: AppTheme.primary),
            title: Text(l10n.profile_dataDiri),
            subtitle: Text(
              '${user['nama'] ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: _openEdit,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.location_on_outlined,
              color: AppTheme.primary,
            ),
            title: Text(l10n.profile_mainAddress),
            subtitle: Text(
              savedAddresses.isNotEmpty
                  ? savedAddresses.first['alamat'] ?? l10n.profile_noAddress
                  : _address.text.isNotEmpty
                  ? _address.text
                  : l10n.profile_noAddress,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: _openEdit,
          ),
          const Divider(height: 1),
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
          // Address management tile - conditional via ternary in children list
          hasAddress
              ? ListTile(
                  leading: const Icon(
                    Icons.list_outlined,
                    color: AppTheme.primary,
                  ),
                  title: const Text('Alamat Tersimpan'),
                  subtitle: Text(
                    '${savedAddresses.length} alamat terdaftar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AddressManagementScreen(),
                    ),
                  ),
                )
              : ListTile(
                  leading: const Icon(
                    Icons.location_off_outlined,
                    color: AppTheme.primary,
                  ),
                  title: const Text('Alamat Tersimpan'),
                  subtitle: Text(l10n.profile_noAddress),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AddressManagementScreen(),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getSavedAddresses(Map<String, dynamic> user) {
    // Backend profil pembeli saat ini menyimpan satu alamat utama di field `alamat`.
    final address = '${user['alamat'] ?? ''}'.trim();
    if (address.isEmpty) return [];
    return [
      {'alamat': address, 'default': true},
    ];
  }
}

/// Halaman pengelolaan alamat utama pembeli.
class AddressManagementScreen extends StatefulWidget {
  const AddressManagementScreen({super.key});
  @override
  State<AddressManagementScreen> createState() =>
      _AddressManagementScreenState();
}

class _AddressManagementScreenState extends State<AddressManagementScreen> {
  late Future<Map<String, dynamic>> _future = _load();
  final _alamatController = TextEditingController();
  late List<Map<String, dynamic>> _addresses = [];

  Future<Map<String, dynamic>> _load() async {
    final user = await Api.profile();
    if (mounted) {
      setState(() {
        _addresses = _getSavedAddresses(user);
      });
    }
    return {'user': user};
  }

  List<Map<String, dynamic>> _getSavedAddresses(Map<String, dynamic> user) {
    final address = '${user['alamat'] ?? ''}'.trim();
    if (address.isEmpty) return [];
    return [
      {'alamat': address, 'default': true},
    ];
  }

  Future<void> _addAddress() async {
    final alamat = _alamatController.text.trim();
    if (alamat.length < 5) {
      showMessage(context, 'Alamat minimal 5 karakter', error: true);
      return;
    }
    final ok = await runAction(
      context,
      () => Api.updateProfile({'alamat': alamat}),
      success: 'Alamat utama disimpan',
    );
    if (ok && mounted) {
      _alamatController.clear();
      _reload();
    }
  }

  Future<void> _removeAddress() async {
    final confirmed = await confirm(
      context,
      title: 'Hapus alamat',
      message: 'Alamat utama akan dihapus dari profil pembeli.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await runAction(
      context,
      () => Api.updateProfile({'alamat': ''}),
      success: 'Alamat dihapus',
    );
    if (ok && mounted) _reload();
  }

  @override
  void dispose() {
    _alamatController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kelola Alamat Utama')),
    body: FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(error: snapshot.error!, onRetry: _reload);
        }
        return _buildAddressList();
      },
    ),
    bottomSheet: Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        left: 20,
        right: 20,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _alamatController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Alamat pengiriman utama',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _alamatController.text.trim().length >= 5
                ? _addAddress
                : null,
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );

  Widget _buildAddressList() {
    if (_addresses.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_off_outlined,
                size: 48, color: AppTheme.textSecondary),
            const SizedBox(height: 16),
            Text('Belum ada alamat',
                style: TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 8),
            Text('Tambahkan alamat pengiriman utama untuk checkout.'),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < _addresses.length; i++) ...[
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.primary,
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              title: Text(_addresses[i]['alamat'] ?? '-'),
              subtitle: _addresses[i]['default']
                  ? Text('Alamat default',
                      style: TextStyle(color: AppTheme.primary, fontSize: 11))
                  : null,
              trailing: IconButton(
                tooltip: 'Hapus alamat utama',
                onPressed: _removeAddress,
                icon: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFC0392B),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}