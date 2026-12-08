import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/charts.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/farmer/farmer_ui.dart';

class FarmerPriceHistoryScreen extends StatefulWidget {
  const FarmerPriceHistoryScreen({super.key});

  @override
  State<FarmerPriceHistoryScreen> createState() =>
      _FarmerPriceHistoryScreenState();
}

class _FarmerPriceHistoryScreenState extends State<FarmerPriceHistoryScreen> {
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load({int? productId}) async {
    final commodities = await Api.farmerPriceCommodities();
    int? selected = productId;
    if (selected == null && commodities.isNotEmpty) {
      selected = int.tryParse(
        '${Map<String, dynamic>.from(commodities.first)['id']}',
      );
    }
    Map<String, dynamic>? detail;
    if (selected != null) {
      detail = await Api.farmerPriceHistory(selected);
    }
    return {
      'commodities': commodities,
      'selected': selected,
      'detail': detail,
    };
  }

  void _select(int? id) {
    setState(() => _future = _load(productId: id));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Riwayat Harga'),
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(
            error: snapshot.error!,
            onRetry: () => _select(null),
          );
        }
        final data = snapshot.data!;
        final commodities = List<dynamic>.from(data['commodities'] ?? []);
        final selected = data['selected'] as int?;
        final detail = data['detail'] is Map
            ? Map<String, dynamic>.from(data['detail'])
            : null;
        final product = detail?['product'] is Map
            ? Map<String, dynamic>.from(detail!['product'])
            : <String, dynamic>{};
        final history = detail == null
            ? <dynamic>[]
            : List<dynamic>.from(detail['history'] ?? []);

        if (commodities.isEmpty) {
          return const EmptyView(
            icon: Icons.show_chart,
            title: 'Belum ada komoditas',
            subtitle: 'Tambahkan komoditas untuk melihat riwayat harga.',
          );
        }

        final prices = history
            .map((e) => num.tryParse('${e['avg_price']}')?.toDouble() ?? 0)
            .toList();
        final labels = history.map((e) => '${e['label']}').toList();
        final avg = prices.isEmpty
            ? 0.0
            : prices.reduce((a, b) => a + b) / prices.length;
        final highest = prices.isEmpty
            ? 0.0
            : prices.reduce((a, b) => a > b ? a : b);
        final lowest = prices.isEmpty
            ? 0.0
            : prices.reduce((a, b) => a < b ? a : b);

        return RefreshIndicator(
          onRefresh: () async => _select(selected),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              DropdownButtonFormField<int>(
                initialValue: selected,
                decoration: const InputDecoration(
                  labelText: 'Pilih komoditas',
                ),
                items: commodities.map((raw) {
                  final item = Map<String, dynamic>.from(raw);
                  return DropdownMenuItem<int>(
                    value: int.tryParse('${item['id']}'),
                    child: Text('${item['nama_produk'] ?? 'Komoditas'}'),
                  );
                }).toList(),
                onChanged: _select,
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryDark, AppTheme.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: AppTheme.cardRadius,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product['nama_produk'] ?? 'Komoditas'}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${rupiah(product['harga'])} / ${product['satuan'] ?? 'unit'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _range(
                          'Harga minimum',
                          product['min_price'] ?? product['harga'],
                        ),
                        _range(
                          'Harga maksimum',
                          product['max_price'] ?? product['harga'],
                        ),
                        _range(
                          'Harga tetap',
                          product['fixed_price'] ?? '-',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FarmerSectionCard(
                title: 'Tren harga rata-rata',
                subtitle: 'Berdasarkan transaksi pesanan selesai',
                child: SimpleLineChart(
                  values: prices,
                  labels: labels,
                  height: 160,
                  color: AppTheme.secondary,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _stat(
                      'Rata-rata',
                      compactRupiah(avg),
                      AppTheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _stat(
                      'Tertinggi',
                      compactRupiah(highest),
                      const Color(0xFF1B7F5A),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _stat(
                      'Terendah',
                      compactRupiah(lowest),
                      const Color(0xFFC0392B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FarmerSectionCard(
                title: 'Rincian per bulan',
                child: history.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'Belum ada transaksi selesai untuk komoditas ini.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : Column(
                        children: history.map((raw) {
                          final item = Map<String, dynamic>.from(raw);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 66,
                                  child: Text(
                                    '${item['label']}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    '${angka(item['total_quantity'])} ${product['satuan'] ?? ''} • ${angka(item['total_orders'])} pesanan',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      rupiah(item['avg_price']),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                    Text(
                                      '${compactRupiah(num.tryParse('${item['min_price']}') ?? 0)} - ${compactRupiah(num.tryParse('${item['max_price']}') ?? 0)}',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _range(String label, dynamic value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 9),
        ),
        const SizedBox(height: 2),
        Text(
          value == '-' ? '-' : rupiah(value),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _stat(String label, String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: AppTheme.radius,
    ),
    child: Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    ),
  );
}
