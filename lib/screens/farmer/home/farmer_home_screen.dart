import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../../shared/chat/chats_screen.dart';
import '../harvest/harvest_calendar_screen.dart';
import '../orders/farmer_orders_screen.dart';
import '../profile/farmer_profile_screen.dart';
import '../products/add_product_screen.dart';

class FarmerHomeScreen extends StatefulWidget {
  const FarmerHomeScreen({super.key});

  @override
  State<FarmerHomeScreen> createState() => _FarmerHomeScreenState();
}

class _FarmerHomeScreenState extends State<FarmerHomeScreen> {
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() async {
    final savedUser = await Api.savedUser;
    final results = await Future.wait<dynamic>([
      Api.farmerDashboard().catchError((_) => <String, dynamic>{}),
      Api.profile().catchError((_) => <String, dynamic>{}),
      Api.orders().catchError((_) => <dynamic>[]),
      Future.value(savedUser ?? <String, dynamic>{}),
    ]);
    final dash = results[0] is Map
        ? Map<String, dynamic>.from(results[0])
        : <String, dynamic>{};
    final profile = results[1] is Map
        ? Map<String, dynamic>.from(results[1])
        : <String, dynamic>{};
    final orders = results[2] is List
        ? List<dynamic>.from(results[2])
        : <dynamic>[];
    final user = results[3] is Map
        ? Map<String, dynamic>.from(results[3])
        : <String, dynamic>{};
    final pending = orders
        .where((o) => o['status']?.toString() == 'pending')
        .length;
    return {
      'user': profile,
      'dash': dash,
      'pending': pending,
      'name': profile['nama'] ?? user['nama'] ?? 'Petani',
    };
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo_putih.png',
            height: 26,
            color: AppTheme.primary,
          ),
          const SizedBox(width: 8),
          const Text(
            'KompasDesa',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppTheme.darkGreen,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChatsScreen()),
          ),
          icon: const Icon(Icons.chat_bubble_outline),
          tooltip: 'Chat',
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
        final data = snapshot.data!;
        final dash = data['dash'] as Map<String, dynamic>;
        final user = data['user'] as Map<String, dynamic>;
        final name = '${data['name']}';
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _greeting(name, user),
              const SizedBox(height: 14),
              _stats(dash, data['pending']),
              const SizedBox(height: 14),
              _quickActions(name),
            ],
          ),
        );
      },
    ),
  );

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  Widget _greeting(String name, Map<String, dynamic> user) {
    final photo = user['profile_image']?.toString();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkGreen,
        borderRadius: AppTheme.cardRadius,
      ),
      child: Row(
        children: [
          UserAvatar(imageUrl: photo, name: name, radius: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo,',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 13,
                  ),
                ),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Text(
                  'Kelola panenmu hari ini',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.gold,
              borderRadius: AppTheme.radius,
            ),
            child: const Icon(Icons.storefront, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _stats(Map<String, dynamic> dash, dynamic pending) {
    final cards = [
      _StatCard(
        'Total produk',
        angka(dash['total_products'] ?? 0),
        Icons.inventory_2_outlined,
        'all',
      ),
      _StatCard(
        'Tersedia',
        angka(dash['available_products'] ?? 0),
        Icons.eco,
        'available',
      ),
      _StatCard(
        'Pesanan masuk',
        angka(dash['total_orders'] ?? 0),
        Icons.receipt_long,
        'orders',
      ),
      _StatCard('Menunggu', angka(pending), Icons.hourglass_top, 'pending'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 4,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.35,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (context, i) => cards[i],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.primary.withValues(alpha: 0.10),
              child: const Icon(
                Icons.payments_outlined,
                color: AppTheme.primary,
              ),
            ),
            title: const Text(
              'Pendapatan selesai',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            subtitle: Text(
              rupiah(dash['total_revenue'] ?? 0),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _quickActions(String name) {
    final actions = [
      _QuickAction(
        'Tambah produk',
        Icons.add_a_photo_outlined,
        () => _navigate((_) => const AddProductScreen()),
      ),
      _QuickAction(
        'Jadwal panen',
        Icons.event_note_outlined,
        () => _navigate((_) => const HarvestCalendarScreen()),
      ),
      _QuickAction(
        'Daftar pesanan',
        Icons.receipt_long_outlined,
        () => _navigate((_) => const FarmerOrdersScreen()),
      ),
      _QuickAction(
        'Profil toko',
        Icons.storefront_outlined,
        () => _navigate((_) => const FarmerProfileScreen()),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: 'Aksi cepat'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: actions
              .map(
                (a) => Card(
                  child: InkWell(
                    onTap: a.onTap,
                    borderRadius: AppTheme.cardRadius,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Icon(a.icon, color: AppTheme.primary, size: 20),
                          const SizedBox(width: 10),
                          Text(
                            a.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Future<void> _navigate(WidgetBuilder builder) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: builder),
    );
    if (changed == true && mounted) _reload();
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final String id;

  const _StatCard(this.label, this.value, this.icon, this.id);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: AppTheme.cardRadius,
      border: Border.all(color: AppTheme.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icon, color: AppTheme.primary, size: 22),
        Text(
          value,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ],
    ),
  );
}

class _QuickAction {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickAction(this.label, this.icon, this.onTap);
}
