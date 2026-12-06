import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/farmer/farmer_ui.dart';
import '../../../widgets/shared/common.dart';

class FarmerBuyersScreen extends StatefulWidget {
  const FarmerBuyersScreen({super.key});

  @override
  State<FarmerBuyersScreen> createState() => _FarmerBuyersScreenState();
}

class _FarmerBuyersScreenState extends State<FarmerBuyersScreen> {
  final _search = TextEditingController();
  late Future<List<dynamic>> _future = _load();

  Future<List<dynamic>> _load() => Api.farmerBuyers(
    search: _search.text.trim().isEmpty ? null : _search.text.trim(),
  );

  void _reload() => setState(() => _future = _load());

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Pembeli'),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Cari nama pembeli',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (_) => _reload(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: FutureBuilder<List<dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _reload);
                }
                final buyers = snapshot.data!;
                if (buyers.isEmpty) {
                  return const EmptyView(
                    icon: Icons.groups_outlined,
                    title: 'Belum ada pembeli',
                    subtitle: 'Pembeli yang bertransaksi akan muncul di sini.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: buyers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final buyer = Map<String, dynamic>.from(buyers[index]);
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: UserAvatar(
                          imageUrl: buyer['profile_image']?.toString(),
                          name: '${buyer['nama']}',
                          radius: 22,
                        ),
                        title: Text(
                          '${buyer['nama']}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 3),
                            Text(
                              '${angka(buyer['total_orders'])} pesanan • ${angka(buyer['completed_orders'])} selesai',
                              style: const TextStyle(fontSize: 11),
                            ),
                            if (buyer['last_order_at'] != null)
                              Text(
                                'Terakhir ${tanggal(buyer['last_order_at'])}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                          ],
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              compactRupiah(
                                num.tryParse('${buyer['total_spent']}') ?? 0,
                              ),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primary,
                              ),
                            ),
                            const Text(
                              'total belanja',
                              style: TextStyle(
                                fontSize: 9,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        onTap: () => _detail(buyer),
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

  void _detail(Map<String, dynamic> buyer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(
                    imageUrl: buyer['profile_image']?.toString(),
                    name: '${buyer['nama']}',
                    radius: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${buyer['nama']}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if ('${buyer['email'] ?? ''}'.isNotEmpty)
                          Text(
                            '${buyer['email']}',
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
              const SizedBox(height: 16),
              if ('${buyer['no_hp'] ?? ''}'.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.phone_outlined,
                    color: AppTheme.primary,
                  ),
                  title: const Text('Nomor HP'),
                  subtitle: Text('${buyer['no_hp']}'),
                ),
              if ('${buyer['alamat'] ?? ''}'.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.location_on_outlined,
                    color: AppTheme.primary,
                  ),
                  title: const Text('Alamat'),
                  subtitle: Text('${buyer['alamat']}'),
                ),
              const Divider(height: 24),
              Row(
                children: [
                  _stat('Pesanan', angka(buyer['total_orders'])),
                  _stat('Selesai', angka(buyer['completed_orders'])),
                  _stat('Batal', angka(buyer['cancelled_orders'])),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Total belanja',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    rupiah(buyer['total_spent']),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
              if (buyer['first_order_at'] != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Pembeli sejak ${tanggal(buyer['first_order_at'])}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    ),
  );
}
