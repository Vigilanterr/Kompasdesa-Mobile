import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../../shared/onboarding_screen.dart';
import '../cart/cart_screen.dart';
import '../orders/user_orders_screen.dart';
import '../../shared/chat/chats_screen.dart';
import '../../shared/negotiation/negotiations_screen.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});
  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late Future<Map<String, dynamic>> _future = Api.profile();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future.then((data) {
      if (!mounted) return;
      setState(() {
        _name.text = '${data['nama'] ?? ''}';
        _phone.text = '${data['no_hp'] ?? ''}';
      });
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _future = Api.profile());
  }

  Future<void> _update() async {
    final ok = await runAction(
      context,
      () => Api.updateProfile({
        'nama': _name.text.trim(),
        'no_hp': _phone.text.trim(),
      }),
      success: 'Profil diperbarui',
    );
    if (ok) _reload();
  }

  Future<void> _changePhoto() async {
    final base64 = await pickImageBase64(context);
    if (base64 == null) return;
    final ok = await runAction(
      context,
      () => Api.uploadProfilePhoto(base64),
      success: 'Foto diperbarui',
    );
    if (ok) _reload();
  }

  Future<void> _logout() async {
    final confirmed = await confirm(
      context,
      title: 'Keluar akun?',
      message: 'Anda perlu masuk kembali untuk melanjutkan.',
      confirmLabel: 'Keluar',
      danger: true,
    );
    if (!confirmed) return;
    await Api.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Profil'),
      actions: [
        CartIconButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CartScreen()),
          ),
        ),
        NotificationButton(),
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
        final data = snapshot.data!;
        final name = '${data['nama'] ?? 'Pembeli'}';
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          UserAvatar(
                            imageUrl: data['profile_image']?.toString(),
                            name: name,
                            radius: 40,
                          ),
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: AppTheme.primary,
                            child: IconButton(
                              onPressed: _changePhoto,
                              icon: const Icon(
                                Icons.camera_alt,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${data['email'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        controller: _name,
                        decoration: const InputDecoration(labelText: 'Nama'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'No. HP'),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _update,
                        child: const Text('Simpan profil'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: const Text('Pesanan saya'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const UserOrdersScreen(),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.handshake_outlined),
                      title: const Text('Negosiasi'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NegotiationsScreen(),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.chat_bubble_outline),
                      title: const Text('Percakapan'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ChatsScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: const Text('Keluar akun'),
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
