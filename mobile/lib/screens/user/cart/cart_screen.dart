import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/notification_button.dart';
import '../orders/user_orders_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late Future<Map<String, dynamic>> _future = Api.cart();
  final _address = TextEditingController();

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _future = Api.cart());
  }

  Future<void> _changeQty(Map<String, dynamic> item, int delta) async {
    final id = int.tryParse('${item['id']}');
    final qty = (num.tryParse('${item['jumlah']}') ?? 0).toInt() + delta;
    if (id == null) return;
    if (qty <= 0) {
      final ok = await runAction(
        context,
        () => Api.removeCartItem(id),
        success: 'Item dihapus',
      );
      if (ok) _reload();
      return;
    }
    final ok = await runAction(
      context,
      () => Api.updateCartItem(id, qty),
      success: 'Jumlah diperbarui',
    );
    if (ok) _reload();
  }

  Future<void> _remove(Map<String, dynamic> item) async {
    final id = int.tryParse('${item['id']}');
    if (id == null) return;
    final ok = await runAction(
      context,
      () => Api.removeCartItem(id),
      success: 'Item dihapus',
    );
    if (ok) _reload();
  }

  Future<void> _checkout() async {
    final address = _address.text.trim();
    if (address.isEmpty) {
      showMessage(context, 'Alamat pengiriman wajib diisi', error: true);
      return;
    }
    final confirmed = await confirm(
      context,
      title: 'Buat pesanan?',
      message: 'Keranjang akan diproses menjadi pesanan.',
      confirmLabel: 'Buat',
    );
    if (!confirmed) return;
    final ok = await runAction(
      context,
      () => Api.checkout(address),
      success: 'Pesanan dibuat',
    );
    if (ok && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const UserOrdersScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Keranjang'),
      actions: const [NotificationButton()],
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
        final cart = snapshot.data!;
        final items = List<dynamic>.from(cart['items'] ?? []);
        if (items.isEmpty) {
          return const EmptyView(
            icon: Icons.shopping_bag_outlined,
            title: 'Keranjang masih kosong',
            subtitle: 'Cari produk lalu tambahkan ke keranjang.',
          );
        }
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...items.map((raw) {
                final item = Map<String, dynamic>.from(raw);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(
                      Icons.shopping_bag_outlined,
                      color: AppTheme.primary,
                    ),
                    title: Text(
                      '${item['nama_produk'] ?? 'Produk'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${rupiah(item['harga_efektif'])} / ${item['satuan'] ?? 'unit'}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => _changeQty(item, -1),
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            size: 20,
                          ),
                        ),
                        Text('${item['jumlah']}'),
                        IconButton(
                          onPressed: () => _changeQty(item, 1),
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                        ),
                        IconButton(
                          onPressed: () => _remove(item),
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: Color(0xFFC0392B),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total: ${rupiah(cart['total'])}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _address,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Alamat / titik penerimaan',
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _checkout,
                        icon: const Icon(Icons.check),
                        label: const Text('Buat pesanan'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
