import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../../shared/onboarding_screen.dart';
import '../harvest/harvest_calendar_screen.dart';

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
  int? _farmerId;

  Future<Map<String, dynamic>> _load() async {
    final user = await Api.savedUser ?? <String, dynamic>{};
    final id = int.tryParse('${user['id']}');
    _farmerId = id;
    if (id == null) return {'farmer': user, 'store': <String, dynamic>{}};
    final profile = await Api.farmerProfile(id);
    final farmer = Map<String, dynamic>.from(profile['farmer']);
    final store = Map<String, dynamic>.from(profile['farmerProfile']);
    if (!mounted) return {'farmer': farmer, 'store': store};
    setState(() {
      _storeName.text = '${store['nama_toko'] ?? farmer['nama'] ?? ''}';
      _location.text = '${store['lokasi'] ?? ''}';
      _description.text = '${store['bio'] ?? store['deskripsi'] ?? ''}';
    });
    return {'farmer': farmer, 'store': store};
  }

  @override
  void initState() {
    super.initState();
    _future.then((data) {
      if (!mounted) return;
      final farmer = Map<String, dynamic>.from(data['farmer']);
      final store = Map<String, dynamic>.from(data['store']);
      setState(() {
        _storeName.text = '${store['nama_toko'] ?? farmer['nama'] ?? ''}';
        _location.text = '${store['lokasi'] ?? ''}';
        _description.text = '${store['bio'] ?? store['deskripsi'] ?? ''}';
      });
    });
  }

  @override
  void dispose() {
    _storeName.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  Future<void> _save() async {
    final id = _farmerId;
    if (id == null) return;
    final ok = await runAction(
      context,
      () => Api.updateFarmerProfile(id, {
        'nama_toko': _storeName.text.trim(),
        'lokasi': _location.text.trim(),
        'deskripsi': _description.text.trim(),
      }),
      success: 'Profil toko disimpan',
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
      title: const Text('Profil toko'),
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
        final name = '${farmer['nama'] ?? 'Petani'}';
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      UserAvatar(name: name, radius: 32),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${farmer['email'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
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
                        controller: _storeName,
                        decoration: const InputDecoration(
                          labelText: 'Nama toko',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _location,
                        decoration: const InputDecoration(labelText: 'Lokasi'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _description,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi toko',
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _save,
                        child: const Text('Simpan profil toko'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.event_note_outlined,
                    color: AppTheme.primary,
                  ),
                  title: const Text('Jadwal panen'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const HarvestCalendarScreen(),
                    ),
                  ),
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
