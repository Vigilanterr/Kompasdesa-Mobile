import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/shared/notification_button.dart';
import '../../shared/orders/order_detail_screen.dart';

class FarmerOrdersScreen extends StatefulWidget {
  const FarmerOrdersScreen({super.key});
  @override
  State<FarmerOrdersScreen> createState() => _FarmerOrdersScreenState();
}

class _FarmerOrdersScreenState extends State<FarmerOrdersScreen> {
  late Future<List<dynamic>> _future = Api.orders();
  String _filter = 'all';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Pesanan masuk'),
      actions: const [NotificationButton()],
    ),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children:
                const [
                      ('all', 'Semua'),
                      ('pending', 'Menunggu'),
                      ('confirmed', 'Dikonfirmasi'),
                      ('processing', 'Diproses'),
                      ('shipped', 'Dikirim'),
                      ('completed', 'Selesai'),
                      ('cancelled', 'Dibatalkan'),
                    ]
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(e.$2),
                          selected: _filter == e.$1,
                          onSelected: (_) => setState(() => _filter = e.$1),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: FutureBuilder<List<dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _reload);
                }
                final orders = snapshot.data!;
                final filtered = _filter == 'all'
                    ? orders
                    : orders
                          .where((o) => o['status']?.toString() == _filter)
                          .toList();
                if (filtered.isEmpty) {
                  return const EmptyView(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum ada pesanan',
                    subtitle: 'Pesanan pembeli akan muncul di sini.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final order = Map<String, dynamic>.from(filtered[index]);
                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.receipt_long_outlined,
                          color: AppTheme.primary,
                        ),
                        title: Text(
                          'Pesanan #${order['id']}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 3),
                            Text(
                              '${rupiah(order['total_harga'])}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            if (order['buyer_nama'] != null)
                              Text(
                                'Pembeli: ${order['buyer_nama']}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: StatusChip(
                          status: order['status']?.toString(),
                        ),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OrderDetailScreen(
                                id: int.tryParse('${order['id']}') ?? 0,
                              ),
                            ),
                          );
                          _reload();
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _reload() async {
    setState(() => _future = Api.orders());
  }
}
