import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import 'negotiation_detail_screen.dart';

class NegotiationsScreen extends StatefulWidget {
  const NegotiationsScreen({super.key});
  @override
  State<NegotiationsScreen> createState() => _NegotiationsScreenState();
}

class _NegotiationsScreenState extends State<NegotiationsScreen> {
  late Future<List<dynamic>> _future = Api.negotiations();
  String _filter = 'all';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Negosiasi'),
      actions: const [NotificationButton()],
    ),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children:
                const [
                      ('all', 'Semua'),
                      ('pending', 'Menunggu'),
                      ('accepted', 'Disetujui'),
                      ('rejected', 'Ditolak'),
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
                final all = snapshot.data!;
                final items = _filter == 'all'
                    ? all
                    : all
                          .where((n) => n['status']?.toString() == _filter)
                          .toList();
                if (items.isEmpty) {
                  return const EmptyView(
                    icon: Icons.handshake_outlined,
                    title: 'Belum ada negosiasi',
                    subtitle: 'Ajukan penawaran dari detail produk.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final n = Map<String, dynamic>.from(items[index]);
                    final card = n['card'] is Map
                        ? Map<String, dynamic>.from(n['card'])
                        : <String, dynamic>{};
                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.handshake_outlined,
                          color: AppTheme.primary,
                        ),
                        title: Text(
                          '${card['product_name'] ?? n['nama_produk'] ?? 'Komoditas'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 3),
                            Text(
                              '${rupiah(card['price'] ?? n['current_price'])} / ${card['unit'] ?? ''}',
                            ),
                            if (card['total'] != null)
                              Text(
                                'Total ${rupiah(card['total'])}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: StatusChip(
                          status: (card['offer_status'] ?? n['status'])
                              .toString(),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NegotiationDetailScreen(
                              id: int.tryParse('${n['id']}') ?? 0,
                            ),
                          ),
                        ),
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
    setState(() => _future = Api.negotiations());
  }
}
