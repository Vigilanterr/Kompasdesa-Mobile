import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_theme.dart';

class FarmerHome extends StatefulWidget {
  const FarmerHome({super.key});
  @override
  State<FarmerHome> createState() => _FarmerHomeState();
}

class _FarmerHomeState extends State<FarmerHome> {
  late Future<Map<String, dynamic>> future;
  @override
  void initState() { super.initState(); future = Api.farmerDashboard(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Dashboard Petani')),
    body: FutureBuilder<Map<String, dynamic>>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      final d = snapshot.data ?? {};
      final cards = [
        ['Total produk', '${d['total_products'] ?? 0}', Icons.inventory_2],
        ['Produk tersedia', '${d['available_products'] ?? 0}', Icons.eco],
        ['Total pesanan', '${d['total_orders'] ?? 0}', Icons.receipt_long],
        ['Pesanan selesai', '${d['completed_orders'] ?? 0}', Icons.task_alt],
      ];
      return ListView(padding: const EdgeInsets.all(18), children: [
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
          color: AppTheme.darkGreen, borderRadius: BorderRadius.circular(18)),
          child: Text('Kelola hasil panen dan pantau penjualanmu.', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white))),
        const SizedBox(height: 16),
        GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, childAspectRatio: 1.35, crossAxisSpacing: 12, mainAxisSpacing: 12),
          itemBuilder: (_, i) => Container(padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Icon(cards[i][2] as IconData, color: AppTheme.green),
                Text(cards[i][1] as String, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text(cards[i][0] as String)])),
        ),
        const SizedBox(height: 16),
        Text('Total pendapatan selesai: Rp${d['total_revenue'] ?? 0}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      ]);
    }),
  );
}
