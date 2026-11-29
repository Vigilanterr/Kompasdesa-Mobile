import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_helpers.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<dynamic>> future;
  @override
  void initState() { super.initState(); future = Api.orders(); }
  Future<void> refresh() async => setState(() => future = Api.orders());

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pesanan')),
    body: FutureBuilder<List<dynamic>>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      final list = snapshot.data ?? [];
      if (list.isEmpty) return const Center(child: Text('Belum ada pesanan.'));
      return RefreshIndicator(onRefresh: refresh, child: ListView.builder(
        padding: const EdgeInsets.all(12), itemCount: list.length,
        itemBuilder: (_, i) {
          final o = Map<String, dynamic>.from(list[i]);
          return Card(color: Colors.white, child: ListTile(
            title: Text('Pesanan #${o['id']}'),
            subtitle: Text('${rupiah(o['total_harga'])} • ${o['status']}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showModalBottomSheet(context: context, builder: (_) => Padding(
              padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Pesanan #${o['id']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text('Status: ${o['status']}'),
                Text('Total: ${rupiah(o['total_harga'])}'),
                if (o['status'] == 'pending') TextButton(
                  onPressed: () async { Navigator.pop(context); await runAction(context, () => Api.cancelOrder(o['id']), onSuccess: refresh); },
                  child: const Text('Batalkan pesanan')),
              ]),
            )),
          ));
        },
      ));
    }),
  );
}
