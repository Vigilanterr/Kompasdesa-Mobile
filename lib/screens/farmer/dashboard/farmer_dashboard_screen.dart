import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/charts.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/farmer/farmer_ui.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../../shared/chat/chats_screen.dart';
import '../../shared/orders/order_detail_screen.dart';
import '../analytics/farmer_analytics_screen.dart';
import '../buyers/farmer_buyers_screen.dart';
import '../commodities/farmer_commodities_screen.dart';
import '../harvest/harvest_calendar_screen.dart';
import '../sales/farmer_sales_screen.dart';
import '../stock/farmer_stock_screen.dart';
import '../target/farmer_target_screen.dart';

class FarmerDashboardScreen extends StatefulWidget {
  const FarmerDashboardScreen({super.key});

  @override
  State<FarmerDashboardScreen> createState() => _FarmerDashboardScreenState();
}

class _FarmerDashboardScreenState extends State<FarmerDashboardScreen> {
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() async {
    final results = await Future.wait<dynamic>([
      Api.farmerDashboard(),
      Api.profile().catchError((_) => <String, dynamic>{}),
      Api.farmerSalesTarget().catchError((_) => null),
    ]);
    final dash = results[0] is Map
        ? Map<String, dynamic>.from(results[0])
        : <String, dynamic>{};
    final profile = results[1] is Map
        ? Map<String, dynamic>.from(results[1])
        : <String, dynamic>{};
    final target = results[2] is Map
        ? Map<String, dynamic>.from(results[2])
        : null;
    return {'dash': dash, 'profile': profile, 'target': target};
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  Future<void> _open(WidgetBuilder builder) =>
      Navigator.push(context, MaterialPageRoute(builder: builder));

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 19) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Dashboard'),
      actions: [
        IconButton(
          onPressed: () => _open((_) => const ChatsScreen()),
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
        final stats = dash['stats'] is Map
            ? Map<String, dynamic>.from(dash['stats'])
            : dash;
        final profile = data['profile'] as Map<String, dynamic>;
        final target = data['target'] as Map<String, dynamic>?;
        final name = '${profile['nama'] ?? 'Petani'}';
        final chart = List<dynamic>.from(dash['sales_chart'] ?? []);
        final lowStock = List<dynamic>.from(dash['low_stock'] ?? []);
        final topProducts = List<dynamic>.from(dash['top_products'] ?? []);
        final recentOrders = List<dynamic>.from(dash['recent_orders'] ?? []);
        final harvest = List<dynamic>.from(dash['harvest_upcoming'] ?? []);

        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              _header(name, profile, stats),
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
                      num.tryParse('${stats['total_revenue']}') ?? 0,
                    ),
                    icon: Icons.payments_outlined,
                    hint: 'Bulan ini ${compactRupiah(num.tryParse('${stats['this_month_revenue']}') ?? 0)}',
                  ),
                  FarmerStatCard(
                    label: 'Pesanan masuk',
                    value: angka(stats['total_orders'] ?? 0),
                    icon: Icons.receipt_long_outlined,
                    color: const Color(0xFF9A6B0B),
                    hint: '${angka(stats['pending_orders'] ?? 0)} menunggu',
                    onTap: () => _open((_) => const FarmerSalesScreen()),
                  ),
                  FarmerStatCard(
                    label: 'Komoditas aktif',
                    value: angka(stats['available_products'] ?? 0),
                    icon: Icons.inventory_2_outlined,
                    color: AppTheme.secondary,
                    hint: '${angka(stats['low_stock_products'] ?? 0)} stok menipis',
                    onTap: () => _open((_) => const FarmerCommoditiesScreen()),
                  ),
                  FarmerStatCard(
                    label: 'Pembeli',
                    value: angka(stats['total_buyers'] ?? 0),
                    icon: Icons.groups_outlined,
                    color: const Color(0xFF7A4FB5),
                    onTap: () => _open((_) => const FarmerBuyersScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _targetCard(target),
              const SizedBox(height: 14),
              FarmerSectionCard(
                title: 'Tren penjualan',
                subtitle: '6 bulan terakhir',
                actionLabel: 'Analitik',
                onAction: () => _open((_) => const FarmerAnalyticsScreen()),
                child: SimpleLineChart(
                  values: chart
                      .map((e) => num.tryParse('${e['revenue']}')?.toDouble() ?? 0)
                      .toList(),
                  labels: chart.map((e) => '${e['label']}').toList(),
                ),
              ),
              if (lowStock.isNotEmpty) ...[
                const SizedBox(height: 14),
                FarmerSectionCard(
                  title: 'Stok menipis',
                  subtitle: 'Segera perbarui agar pembeli tidak kehabisan',
                  actionLabel: 'Kelola',
                  onAction: () => _open((_) => const FarmerStockScreen()),
                  child: Column(
                    children: lowStock.map((raw) {
                      final item = Map<String, dynamic>.from(raw);
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: _thumb('${item['foto_produk'] ?? ''}'),
                        title: Text(
                          '${item['nama_produk'] ?? 'Komoditas'}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: Text(
                          '${angka(item['stok'])} ${item['satuan'] ?? ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFC0392B),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              if (topProducts.isNotEmpty) ...[
                const SizedBox(height: 14),
                FarmerSectionCard(
                  title: 'Produk terlaris',
                  subtitle: 'Berdasarkan pendapatan pesanan selesai',
                  child: SizedBox(
                    height: 154,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: topProducts.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final item = Map<String, dynamic>.from(
                          topProducts[index],
                        );
                        return Container(
                          width: 132,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.primarySoft,
                            borderRadius: AppTheme.radius,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: item['foto_produk'] != null
                                    ? Image.network(
                                        '${item['foto_produk']}',
                                        height: 62,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            _thumb('', height: 62),
                                      )
                                    : _thumb('', height: 62),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${item['nama_produk'] ?? 'Komoditas'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${angka(item['sold'])} ${item['satuan'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                compactRupiah(
                                  num.tryParse('${item['revenue']}') ?? 0,
                                ),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FarmerSectionCard(
                title: 'Pesanan terbaru',
                actionLabel: 'Semua',
                onAction: () => _open((_) => const FarmerSalesScreen()),
                child: recentOrders.isEmpty
                    ? const Text(
                        'Belum ada pesanan.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      )
                    : Column(
                        children: recentOrders.map((raw) {
                          final order = Map<String, dynamic>.from(raw);
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: AppTheme.primarySoft,
                              child: const Icon(
                                Icons.receipt_long_outlined,
                                size: 18,
                                color: AppTheme.primary,
                              ),
                            ),
                            title: Text(
                              'Pesanan #${order['id']}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${order['buyer_nama'] ?? 'Pembeli'} • ${tanggal(order['created_at'])}',
                              style: const TextStyle(fontSize: 11),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  rupiah(order['total_harga']),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                StatusChip(status: '${order['status']}'),
                              ],
                            ),
                            onTap: () => _open(
                              (_) => OrderDetailScreen(
                                id: int.tryParse('${order['id']}') ?? 0,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
              ),
              if (harvest.isNotEmpty) ...[
                const SizedBox(height: 14),
                FarmerSectionCard(
                  title: 'Jadwal panen terdekat',
                  actionLabel: 'Kalender',
                  onAction: () => _open((_) => const HarvestCalendarScreen()),
                  child: Column(
                    children: harvest.map((raw) {
                      final item = Map<String, dynamic>.from(raw);
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.event_available_outlined,
                          color: AppTheme.primary,
                        ),
                        title: Text(
                          '${item['nama_produk'] ?? 'Komoditas'}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${angka(item['estimasi_jumlah'])} ${item['satuan'] ?? ''}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Text(
                          tanggal(item['tanggal']),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );

  Widget _header(
    String name,
    Map<String, dynamic> profile,
    Map<String, dynamic> stats,
  ) {
    final growth = num.tryParse('${stats['revenue_growth']}') ?? 0;
    return Container(
      padding: const EdgeInsets.all(18),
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
          Row(
            children: [
              UserAvatar(
                imageUrl: profile['profile_image']?.toString(),
                name: name,
                radius: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_greeting,',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              GrowthChip(value: growth),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Pendapatan bulan ini',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            rupiah(stats['this_month_revenue'] ?? 0),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${angka(stats['completed_orders'] ?? 0)} pesanan selesai • ${angka(stats['total_buyers'] ?? 0)} pembeli',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _targetCard(Map<String, dynamic>? target) {
    if (target == null) {
      return FarmerSectionCard(
        title: 'Target penjualan',
        subtitle: 'Belum ada target. Tetapkan target untuk memantau progres.',
        child: OutlinedButton.icon(
          onPressed: () async {
            await _open((_) => const FarmerTargetScreen());
            _reload();
          },
          icon: const Icon(Icons.flag_outlined),
          label: const Text('Atur target penjualan'),
        ),
      );
    }
    final percent = num.tryParse('${target['progress']}') ?? 0;
    return FarmerSectionCard(
      title: 'Target penjualan',
      subtitle:
          '${rupiah(target['achieved'])} dari ${rupiah(target['target_amount'])}',
      actionLabel: 'Ubah',
      onAction: () async {
        await _open((_) => const FarmerTargetScreen());
        _reload();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${percent.toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
              const Spacer(),
              Text(
                'Sisa ${compactRupiah(num.tryParse('${target['remaining']}') ?? 0)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FarmerProgress(percent: percent.toDouble()),
        ],
      ),
    );
  }

  Widget _thumb(String url, {double height = 40}) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: url.isNotEmpty
        ? Image.network(
            url,
            width: height,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _thumbPlaceholder(height),
          )
        : _thumbPlaceholder(height),
  );

  Widget _thumbPlaceholder(double size) => Container(
    width: size,
    height: size,
    color: AppTheme.primarySoft,
    child: const Icon(
      Icons.agriculture_outlined,
      size: 18,
      color: AppTheme.textSecondary,
    ),
  );
}
