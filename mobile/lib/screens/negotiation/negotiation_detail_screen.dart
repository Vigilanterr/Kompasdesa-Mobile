import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_helpers.dart';

class NegotiationDetailScreen extends StatefulWidget {
  final int id;
  const NegotiationDetailScreen({super.key, required this.id});
  @override
  State<NegotiationDetailScreen> createState() => _NegotiationDetailScreenState();
}

class _NegotiationDetailScreenState extends State<NegotiationDetailScreen> {
  late Future<Map<String, dynamic>> future;
  final price = TextEditingController();
  final quantity = TextEditingController();
  final message = TextEditingController();
  @override
  void initState() { super.initState(); future = Api.negotiation(widget.id); }
  Future<void> reload() async => setState(() => future = Api.negotiation(widget.id));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail negosiasi')),
    body: FutureBuilder<Map<String, dynamic>>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      final n = snapshot.data ?? {};
      final offers = List<dynamic>.from(n['offers'] ?? []);
      return ListView(padding: const EdgeInsets.all(18), children: [
        Text('${n['nama_produk']}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        Text('Status: ${n['status']}'),
        const SizedBox(height: 14),
        ...offers.map((o) => Card(color: Colors.white, child: ListTile(
          title: Text(rupiah(o['price'])),
          subtitle: Text('Jumlah: ${o['quantity']} • ${o['message'] ?? ''}'),
          trailing: Text('${o['status']}'),
        ))),
        if (n['status'] == 'pending') ...[
          const SizedBox(height: 12),
          TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga balasan')),
          const SizedBox(height: 10),
          TextField(controller: quantity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Jumlah')),
          const SizedBox(height: 10),
          TextField(controller: message, decoration: const InputDecoration(labelText: 'Pesan')),
          const SizedBox(height: 10),
          ElevatedButton(onPressed: () => runAction(context, () => Api.counterNegotiation(
            widget.id, num.tryParse(price.text) ?? 0, num.tryParse(quantity.text) ?? 0, message.text),
            onSuccess: reload), child: const Text('Kirim penawaran balasan')),
          OutlinedButton(onPressed: () => runAction(context, () => Api.acceptNegotiation(widget.id), onSuccess: reload),
            child: const Text('Terima penawaran')),
          TextButton(onPressed: () => runAction(context, () => Api.rejectNegotiation(widget.id), onSuccess: reload),
            child: const Text('Tolak negosiasi')),
        ],
      ]);
    }),
  );
}
