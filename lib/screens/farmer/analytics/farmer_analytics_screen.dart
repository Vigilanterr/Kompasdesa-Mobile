import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/charts.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/farmer/farmer_ui.dart';
import '../../../widgets/shared/common.dart';

class FarmerAnalyticsScreen extends StatefulWidget {
  const FarmerAnalyticsScreen({super.key});

  @override
  State<FarmerAnalyticsScreen> createState() => _FarmerAnalyticsScreenState();
}

class _FarmerAnalyticsScreenState extends State<FarmerAnalyticsScreen> {
  int _months = 6;
  late Future<Map<String, dynamic>> _future = Api.farmerAnalytics(
    months: _months,
  );

  void _setRange(int months) {
    setState(() {
      _months = months;
      _future = Api.farmerAnalytics(months: months);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Analitik'),
      actions: [
        IconButton(
          onPressed: () => _setRange(_months),
          icon: const Icon(Icons.refresh),
          tooltip: 'Muat ulang',
        ),
      ],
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
            onRetry: () => _setRange(_months),
          );
        }
        final data = snapshot.data!;
        final summary = data['summary'] is Map
            ? Map<String, dynamic>.from(data['summary'])
            : <String, dynamic>{};
        final chart = List<dynamic>.from(data['sales_chart'] ?? []);
        final categories = List<dynamic>.from(
          data['category_distribution'] ?? [],
        );
        final statuses = data['status_counts'] is Map
            ? Map<String, dynamic>.from(data['status_counts'])
            : <String, dynamic>{};
        final buyers = List<dynamic>.from(data['top_buyers'] ?? []);
        final products = List<dynamic>.from(data['top_products'] ?? []);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Row(
              children: [
                const Text(
                  'Periode',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('6 bulan'),
                  selected: _months == 6,
                  onSelected: (_) => _setRange(6),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('12 bulan'),
                  selected: _months == 12,
                  onSelected: (_) => _setRange(12),
                ),
              ],
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.2,
              children: [
                FarmerStatCard(
                  label: 'Total pendapatan',
                  value: compactRupiah(
                    num.tryParse('${summary['revenue']}') ?? 0,
                  ),
                  icon: Icons.payments_outlined,
                ),
                FarmerStatCard(
                  label: 'Rata-rata pesanan',
                  value: compactRupiah(
                    num.tryParse('${summary['avg_order_value']}') ?? 0,
                  ),
                  icon: Icons.calculate_outlined,
                  color: AppTheme.secondary,
                ),
                FarmerStatCard(
                  label: 'Pembeli unik',
                  value: angka(summary['total_buyers'] ?? 0),
                  icon: Icons.groups_outlined,
                  color: const Color(0xFF7A4FB5),
                ),
                FarmerStatCard(
                  label: 'Rating toko',
                  value:
                      '${(num.tryParse('${summary['avg_rating']}') ?? 0).toStringAsFixed(1)} / 5',
                  icon: Icons.star_outline,
                  color: const Color(0xFF9A6B0B),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FarmerSectionCard(
              title: 'Pendapatan',
              subtitle: 'Pesanan selesai per bulan',
              child: SimpleLineChart(
                values: chart
                    .map((e) => num.tryParse('${e['revenue']}')?.toDouble() ?? 0)
                    .toList(),
                labels: chart.map((e) => '${e['label']}').toList(),
              ),
            ),
            const SizedBox(height: 14),
            FarmerSectionCard(
              title: 'Jumlah pesanan',
              subtitle: 'Volume pesanan selesai per bulan',
              child: SimpleBarChart(
                items: chart
                    .map(
                      (e) => (
                        '${e['label']}',
                        num.tryParse('${e['orders']}') ?? 0,
                      ),
                    )
                    .toList(),
                color: AppTheme.secondary,
              ),
            ),
            const SizedBox(height: 14),
            FarmerSectionCard(
              title: 'Kontribusi kategori',
              subtitle: 'Pendapatan per kategori komoditas',
              child: HorizontalBars(
                items: categories
                    .map(
                      (e) => (
                        '${e['label']}',
                        num.tryParse('${e['value']}') ?? 0,
                      ),
                    )
                    .toList(),
                formatter: (value) => compactRupiah(value),
              ),
            ),
            const SizedBox(height: 14),
            FarmerSectionCard(
              title: 'Status pesanan',
              subtitle: 'Distribusi seluruh pesanan',
              child: HorizontalBars(
                items: [
                  ('Menunggu', num.tryParse('${statuses['pending']}') ?? 0),
                  ('Diproses', num.tryParse('${statuses['processing']}') ?? 0),
                  ('Dikirim', num.tryParse('${statuses['shipped']}') ?? 0),
                  ('Selesai', num.tryParse('${statuses['completed']}') ?? 0),
                  ('Dibatalkan', num.tryParse('${statuses['cancelled']}') ?? 0),
                ],
                color: const Color(0xFF9A6B0B),
              ),
            ),
            const SizedBox(height: 14),
            FarmerSectionCard(
              title: 'Pembeli teratas',
              child: buyers.isEmpty
                  ? const Text(
                      'Belum ada pembeli.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    )
                  : Column(
                      children: buyers.map((raw) {
                        final buyer = Map<String, dynamic>.from(raw);
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: UserAvatar(
                            imageUrl: buyer['profile_image']?.toString(),
                            name: '${buyer['nama']}',
                            radius: 16,
                          ),
                          title: Text(
                            '${buyer['nama']}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${angka(buyer['total_orders'])} pesanan',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Text(
                            compactRupiah(
                              num.tryParse('${buyer['total_spent']}') ?? 0,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),
            const SizedBox(height: 14),
            FarmerSectionCard(
              title: 'Produk terlaris',
              child: products.isEmpty
                  ? const Text(
                      'Belum ada penjualan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    )
                  : Column(
                      children: products.map((raw) {
                        final product = Map<String, dynamic>.from(raw);
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.inventory_2_outlined,
                            color: AppTheme.primary,
                          ),
                          title: Text(
                            '${product['nama_produk']}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${angka(product['sold'])} ${product['satuan'] ?? ''} terjual',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Text(
                            compactRupiah(
                              num.tryParse('${product['revenue']}') ?? 0,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        );
      },
    ),
  );
}
