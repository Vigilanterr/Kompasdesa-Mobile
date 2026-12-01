import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';

class NegotiationDetailScreen extends StatefulWidget {
  final int id;
  const NegotiationDetailScreen({super.key, required this.id});

  @override
  State<NegotiationDetailScreen> createState() =>
      _NegotiationDetailScreenState();
}

class _NegotiationDetailScreenState extends State<NegotiationDetailScreen> {
  late Future<Map<String, dynamic>> _future = Api.negotiation(widget.id);
  final _price = TextEditingController();
  final _quantity = TextEditingController();
  final _message = TextEditingController();
  String? _role;

  @override
  void initState() {
    super.initState();
    Api.role.then((role) {
      if (mounted) setState(() => _role = role);
    });
  }

  Future<void> _reload() async {
    setState(() => _future = Api.negotiation(widget.id));
  }

  Future<void> _counter() async {
    final price = num.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final qty = num.tryParse(_quantity.text);
    if (price == null || price <= 0 || qty == null || qty < 1) {
      showMessage(context, 'Harga dan jumlah wajib diisi', error: true);
      return;
    }
    final ok = await runAction(
      context,
      () => Api.counterNegotiation(widget.id, price, qty, _message.text.trim()),
      success: 'Penawaran balasan terkirim',
    );
    if (ok) {
      _message.clear();
      _reload();
    }
  }

  Future<void> _accept() async {
    final ok = await runAction(
      context,
      () => Api.acceptNegotiation(widget.id),
      success: 'Penaworan diterima',
    );
    if (ok) _reload();
  }

  Future<void> _reject() async {
    final ok = await runAction(
      context,
      () => Api.rejectNegotiation(widget.id),
      success: 'Penaworan ditolak',
    );
    if (ok) _reload();
  }

  Future<void> _toCart() async {
    final ok = await runAction(
      context,
      () => Api.negotiationToCart(widget.id),
      success: 'Masuk keranjang dengan harga kesepakatan',
    );
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail negosiasi')),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(error: snapshot.error!, onRetry: _reload);
        }
        final n = snapshot.data ?? {};
        final product = Map<String, dynamic>.from(n['product'] ?? {});
        final offers = List<dynamic>.from(n['offers'] ?? []);
        final status = n['status']?.toString();
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${product['nama_produk'] ?? 'Komoditas'}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  StatusChip(status: status),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '${rupiah(product['harga'] ?? 0)} / ${product['satuan'] ?? 'unit'}',
              ),
              const SizedBox(height: 12),
              ...offers.map(
                (o) => Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(rupiah(o['price'])),
                    subtitle: Text(
                      'Jumlah: ${angka(o['quantity'])} • ${o['message'] ?? ''}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    trailing: Text('${o['status']}'),
                  ),
                ),
              ),
              if (status == 'pending') ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Harga balasan'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _quantity,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jumlah'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _message,
                  decoration: const InputDecoration(labelText: 'Pesan'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: _counter,
                  child: const Text('Kirim penawaran balasan'),
                ),
                if (_role == 'petani')
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _accept,
                          child: const Text('Terima'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextButton(
                          onPressed: _reject,
                          child: const Text('Tolak'),
                        ),
                      ),
                    ],
                  ),
              ],
              if (status == 'accepted' && _role == 'pembeli') ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _toCart,
                  icon: const Icon(Icons.shopping_cart_outlined),
                  label: const Text('Lanjut beli dengan harga kesepakatan'),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}
