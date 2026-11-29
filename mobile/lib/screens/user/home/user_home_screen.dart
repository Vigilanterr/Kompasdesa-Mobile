import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});
  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() async {
    final user = await Api.profile();
    final cart = await Api.cart();
    final orders = await Api.orders();
    final pending = orders
        .where((o) => o['status']?.toString() == 'pending')
        .length;
    return {
      'user': user,
      'cart': cart,
      'pending': pending,
      'name': user['nama'] ?? 'Pembeli',
    };
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Beranda'),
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
        final data = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _greeting(
                data['name'] as String,
                data['user'] as Map<String, dynamic>,
              ),
              const SizedBox(height: 14),
              CartSummaryCard(
                items: List<dynamic>.from(data['cart']['items'] ?? []),
              ),
              const SizedBox(height: 14),
              _pendingOrders(data['pending'] as int),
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
                  'Dapatkan hasil panen terbaru dari petani',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pendingOrders(int pending) {
    return pending > 0
        ? Card(
            child: ListTile(
              leading: const Icon(
                Icons.schedule_outlined,
                color: AppTheme.primary,
              ),
              title: Text('$pending pesanan menunggu'),
            ),
          )
        : const SizedBox.shrink();
  }
}

class CartSummaryCard extends StatelessWidget {
  final List<dynamic> items;
  const CartSummaryCard({required this.items, super.key});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final total = items.fold(0, (sum, item) {
      final it = Map<String, dynamic>.from(item);
      return sum +
          (num.tryParse('${it['subtotal'] ?? it['total'] ?? 0}') ?? 0).toInt();
    });
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(
              Icons.shopping_bag_outlined,
              color: AppTheme.primary,
            ),
            title: const Text('Keranjang'),
            trailing: Text(
              '${items.length} item',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                '${item['nama_produk'] ?? 'Produk'} × ${item['jumlah']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const Divider(height: 24),
          ListTile(
            title: const Text(
              'Total',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            trailing: Text(
              rupiah(total),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
