import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../checkout/checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late Future<Map<String, dynamic>> _future = Api.cart();
  final Set<int> _selected = <int>{};

  bool _isSelected(Map<String, dynamic> item) =>
      _selected.contains(int.tryParse('${item['id']}') ?? 0);

  void _toggle(Map<String, dynamic> item, bool value) {
    final id = int.tryParse('${item['id']}') ?? 0;
    setState(() {
      if (value) {
        _selected.add(id);
      } else {
        _selected.remove(id);
      }
    });
  }

  Future<void> _reload() async {
    setState(() => _future = Api.cart());
    await CartCount.refresh();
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Keranjang'),
      actions: [
        CartIconButton(onPressed: () {}),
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
        final cart = snapshot.data!;
        final items = List<dynamic>.from(cart['items'] ?? []);
        if (items.isEmpty) {
          return const EmptyView(
            icon: Icons.shopping_bag_outlined,
            title: 'Keranjang masih kosong',
            subtitle: 'Cari produk lalu tambahkan ke keranjang.',
          );
        }
        final selectedItems = items
            .where((raw) => _isSelected(Map<String, dynamic>.from(raw)))
            .cast<Map<String, dynamic>>()
            .toList();
        final total = selectedItems.fold<num>(
          0,
          (sum, item) =>
              sum +
              ((num.tryParse('${item['subtotal'] ?? item['total'] ?? 0}') ??
                      0) *
                  (num.tryParse('${item['jumlah']}') ?? 1)),
        );
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                title: Text('${items.length} produk'),
                subtitle: const Text('Pilih item untuk checkout'),
                leading: Checkbox(
                  tristate: true,
                  value: _selected.isEmpty
                      ? false
                      : _selected.length == items.length
                      ? true
                      : null,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: (value) => setState(() {
                    if (value == true) {
                      _selected.addAll(
                        items
                            .map((item) => int.tryParse('${item['id']}') ?? 0)
                            .where((id) => id > 0),
                      );
                    } else {
                      _selected.clear();
                    }
                  }),
                ),
              ),
              ...items.map((raw) {
                final item = Map<String, dynamic>.from(raw);
                final isSelected = _isSelected(item);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Checkbox(
                      value: isSelected,
                      onChanged: (value) => _toggle(item, value ?? false),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    title: Text(
                      '${item['nama_produk'] ?? 'Produk'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${rupiah(item['harga_efektif'])} / ${item['satuan'] ?? 'unit'}',
                    ),
                    isThreeLine: false,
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
                        'Total: ${rupiah(total)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: selectedItems.isEmpty
                            ? null
                            : () => _checkout(selectedItems),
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

  void _checkout(List<Map<String, dynamic>> selectedItems) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(selectedItems: selectedItems),
      ),
    );
  }
}
