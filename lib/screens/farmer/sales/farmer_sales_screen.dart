import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/farmer/farmer_ui.dart';
import '../../../widgets/shared/common.dart';
import '../../shared/orders/order_detail_screen.dart';

class FarmerSalesScreen extends StatefulWidget {
  const FarmerSalesScreen({super.key});

  @override
  State<FarmerSalesScreen> createState() => _FarmerSalesScreenState();
}

class _FarmerSalesScreenState extends State<FarmerSalesScreen> {
  final _search = TextEditingController();
  late Future<List<dynamic>> _future = _load();
  String _status = 'all';
  DateTime? _from;
  DateTime? _to;

  static const _filters = [
    ('all', 'Semua'),
    ('pending', 'Menunggu'),
    ('processing', 'Diproses'),
    ('shipped', 'Dikirim'),
    ('completed', 'Selesai'),
    ('cancelled', 'Batal'),
  ];

  String _iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<List<dynamic>> _load() => Api.farmerSales(
    status: _status == 'all' ? null : _status,
    search: _search.text.trim().isEmpty ? null : _search.text.trim(),
    from: _from == null ? null : _iso(_from!),
    to: _to == null ? null : _iso(_to!),
  );

  Future<void> _pickDate({required bool start}) async {
    final initial = (start ? _from : _to) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _from = picked;
        if (_to != null && _to!.isBefore(picked)) _to = picked;
      } else {
        _to = picked;
        if (_from != null && _from!.isAfter(picked)) _from = picked;
      }
      _future = _load();
    });
  }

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
      title: const Text('Riwayat Penjualan'),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari pembeli atau ID pesanan',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _search.clear();
                        _reload();
                      },
                      icon: const Icon(Icons.close),
                    ),
            ),
            onSubmitted: (_) => _reload(),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: _filters.map((item) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(item.$2),
                  selected: _status == item.$1,
                  onSelected: (_) {
                    setState(() => _status = item.$1);
                    _reload();
                  },
                ),
              );
            }).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickDate(start: true),
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(
                    _from == null ? 'Dari tanggal' : _iso(_from!),
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickDate(start: false),
                  icon: const Icon(Icons.event_available_outlined, size: 16),
                  label: Text(
                    _to == null ? 'Sampai tanggal' : _iso(_to!),
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
              if (_from != null || _to != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _from = null;
                      _to = null;
                      _future = _load();
                    });
                  },
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Hapus tanggal',
                ),
              ],
            ],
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
                final sales = snapshot.data!;
                if (sales.isEmpty) {
                  return const EmptyView(
                    icon: Icons.history,
                    title: 'Belum ada riwayat',
                    subtitle: 'Transaksi yang masuk akan tampil di sini.',
                  );
                }
                final revenue = sales.fold<num>(0, (sum, raw) {
                  final order = Map<String, dynamic>.from(raw);
                  return order['status'] == 'completed'
                      ? sum + (num.tryParse('${order['total_harga']}') ?? 0)
                      : sum;
                });
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: AppTheme.cardRadius,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.payments_outlined,
                            color: AppTheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${sales.length} transaksi',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            compactRupiah(revenue),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...sales.map((raw) => _card(Map<String, dynamic>.from(raw))),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    ),
  );

  Widget _card(Map<String, dynamic> sale) {
    final items = List<dynamic>.from(sale['items'] ?? []);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: AppTheme.cardRadius,
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrderDetailScreen(
                id: int.tryParse('${sale['id']}') ?? 0,
              ),
            ),
          );
          _reload();
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pesanan #${sale['id']}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${tanggalWaktu(sale['created_at'])}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusChip(status: '${sale['status']}'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  UserAvatar(
                    imageUrl: sale['buyer_image']?.toString(),
                    name: '${sale['buyer_nama'] ?? 'Pembeli'}',
                    radius: 14,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${sale['buyer_nama'] ?? 'Pembeli'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    rupiah(sale['total_harga']),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
              if (items.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  items
                      .take(2)
                      .map(
                        (e) =>
                            '${Map<String, dynamic>.from(e)['nama_produk']} (${angka(Map<String, dynamic>.from(e)['jumlah'])})',
                      )
                      .join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
}
