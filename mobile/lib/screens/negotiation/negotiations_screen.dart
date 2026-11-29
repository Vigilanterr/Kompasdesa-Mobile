import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_helpers.dart';
import 'negotiation_detail_screen.dart';

class NegotiationsScreen extends StatefulWidget {
  const NegotiationsScreen({super.key});
  @override
  State<NegotiationsScreen> createState() => _NegotiationsScreenState();
}

class _NegotiationsScreenState extends State<NegotiationsScreen> {
  late Future<List<dynamic>> future;
  @override
  void initState() { super.initState(); future = Api.negotiations(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Negosiasi')),
    body: FutureBuilder<List<dynamic>>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      final list = snapshot.data ?? [];
      if (list.isEmpty) return const Center(child: Text('Belum ada negosiasi.'));
      return ListView.builder(itemCount: list.length, itemBuilder: (_, i) {
        final n = Map<String, dynamic>.from(list[i]);
        final card = Map<String, dynamic>.from(n['card'] ?? {});
        return ListTile(
          title: Text('${n['nama_produk'] ?? card['product_name'] ?? 'Komoditas'}'),
          subtitle: Text('${rupiah(card['price'] ?? n['current_price'])} • ${n['status']}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => NegotiationDetailScreen(id: n['id']))),
        );
      });
    }),
  );
}
