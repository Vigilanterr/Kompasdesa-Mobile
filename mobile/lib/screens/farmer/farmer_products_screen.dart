import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_helpers.dart';

class FarmerProductsScreen extends StatefulWidget {
  const FarmerProductsScreen({super.key});
  @override
  State<FarmerProductsScreen> createState() => _FarmerProductsScreenState();
}

class _FarmerProductsScreenState extends State<FarmerProductsScreen> {
  late Future<List<dynamic>> future;
  int? farmerId;
  @override
  void initState() {
    super.initState();
    future = _loadProducts();
  }

  Future<List<dynamic>> _loadProducts() async {
    final user = await Api.savedUser;
    farmerId = int.tryParse('${user?['id']}');
    final products = await Api.products();
    return products.where((p) => int.tryParse('${p['farmer_id']}') == farmerId).toList();
  }
  Future<void> refresh() async => setState(() => future = _loadProducts());

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Produk saya')),
    body: FutureBuilder<List<dynamic>>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      final list = snapshot.data ?? [];
      if (list.isEmpty) return const Center(child: Text('Belum ada produk.'));
      return RefreshIndicator(onRefresh: refresh, child: ListView.builder(
        padding: const EdgeInsets.all(12), itemCount: list.length,
        itemBuilder: (_, i) {
          final p = Map<String, dynamic>.from(list[i]);
          return Card(color: Colors.white, child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.agriculture)),
            title: Text('${p['nama_produk']}'),
            subtitle: Text('${rupiah(p['harga'])} • Stok ${p['stok']}'),
            trailing: Text('${p['status'] ?? ''}'),
          ));
        },
      ));
    }),
  );
}
