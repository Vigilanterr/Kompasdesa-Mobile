import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_helpers.dart';
import '../../core/app_theme.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late Future<Map<String, dynamic>> future;
  final address = TextEditingController();
  @override
  void initState() { super.initState(); future = Api.cart(); }
  Future<void> refresh() async => setState(() => future = Api.cart());

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Keranjang')),
    body: FutureBuilder<Map<String, dynamic>>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      final cart = snapshot.data ?? {};
      final items = List<dynamic>.from(cart['items'] ?? []);
      if (items.isEmpty) return const Center(child: Text('Keranjang masih kosong.'));
      return ListView(padding: const EdgeInsets.all(16), children: [
        ...items.map((raw) {
          final item = Map<String, dynamic>.from(raw);
          return Card(color: Colors.white, child: ListTile(
            title: Text('${item['nama_produk']}'),
            subtitle: Text('${rupiah(item['harga_efektif'])} × ${item['jumlah']} ${item['satuan'] ?? ''}'),
            trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () =>
              runAction(context, () => Api.removeCartItem(item['id']), onSuccess: refresh)),
          ));
        }),
        const SizedBox(height: 12),
        Text('Total ${rupiah(cart['total'])}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.green)),
        const SizedBox(height: 16),
        TextField(controller: address, maxLines: 3, decoration: const InputDecoration(labelText: 'Alamat pengiriman')),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: () => runAction(context, () async {
          await Api.checkout(address.text.trim());
          await refresh();
        }), child: const Text('Buat pesanan')),
      ]);
    }),
  );
}
