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
    final future = Api.cart();
    setState(() => _future = future);
    try {
      final cart = await future;
      final validIds = List<dynamic>.from(cart['items'] ?? [])
          .map((raw) => int.tryParse('${raw['id']}') ?? 0)
          .where((id) => id > 0)
          .toSet();
      if (mounted) {
        setState(() => _selected.removeWhere((id) => !validIds.contains(id)));
      }
    } catch (_) {
      // FutureBuilder menampilkan error; pilihan yang tersimpan tidak diubah.
    }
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

        // Group items by farmer_id, preserving original order within each group
        final groups = <Map<String, dynamic>>[];
        final byFarmer = <int, Map<String, dynamic>>{};
        for (final raw in items) {
          final item = Map<String, dynamic>.from(raw);
          final farmerId = int.tryParse('${item['farmer_id']}') ?? 0;
          final name = item['farmer_nama']?.toString() ??
              item['nama_petani']?.toString() ??
              'Petani';
          final group = byFarmer[farmerId];
          if (group == null) {
            final g = <String, dynamic>{
              'farmer_id': farmerId,
              'farmer_name': name,
              'farmer_photo': item['farmer_photo']?.toString(),
              'items': <Map<String, dynamic>>[],
            };
            byFarmer[farmerId] = g;
            groups.add(g);
          }
          byFarmer[farmerId]!['items']
              .add(item);
        }

        final selectedItems = items
            .map((raw) => Map<String, dynamic>.from(raw))
            .where(_isSelected)
            .toList();
        final total = selectedItems.fold<num>(
          0,
          (sum, item) =>
              sum +
              (num.tryParse('${item['harga_efektif'] ?? item['harga'] ?? 0}') ??
                  0) *
                  (num.tryParse('${item['jumlah']}') ?? 1),
        );

        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: _buildChildren(
              items, groups, selectedItems, total,
            ),
          ),
        );
      },
    ),
  );

  List<Widget> _buildChildren(
    List<dynamic> items,
    List<Map<String, dynamic>> groups,
    List<Map<String, dynamic>> selectedItems,
    num total,
  ) {
    final List<Widget> children = [];

    // Select-all header
    children.add(ListTile(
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
                  .map(
                    (item) => int.tryParse('${item['id']}') ?? 0,
                  )
                  .where((id) => id > 0),
            );
          } else {
            _selected.clear();
          }
        }),
      ),
      title: Text('${items.length} produk'),
      subtitle: const Text('Pilih item untuk checkout'),
    ));

    // Farmer groups with select-all
    for (final group in groups) {
      children.add(Card(
        margin: const EdgeInsets.only(bottom: 4),
        child: ListTile(
            leading: Checkbox(
              tristate: true,
              value: (() {
                final groupItems =
                    List<Map<String, dynamic>>.from(group['items']);
                final selCount =
                    groupItems.where(_isSelected).length;
                if (selCount == 0) return false;
                if (selCount == groupItems.length) return true;
                return null;
              })(),
              materialTapTargetSize:
                  MaterialTapTargetSize.shrinkWrap,
              onChanged: (value) {
                final groupItems =
                    List<Map<String, dynamic>>.from(group['items']);
                _toggleFarmerItems(groupItems, value ?? false);
              },
            ),
            title: Row(
              children: [
                UserAvatar(
                  imageUrl: group['farmer_photo']?.toString(),
                  name: '${group['farmer_name'] ?? 'Petani'}',
                  radius: 14,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Toko ${group['farmer_name']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppTheme.primary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            subtitle: Text(
              '${group['items'].length} produk',
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ));
      // Items in this farmer group
      for (final raw in group['items'] as List<dynamic>) {
        final item = Map<String, dynamic>.from(raw);
        final isSelected = _isSelected(item);
        children.add(Card(
          margin: const EdgeInsets.only(bottom: 6),
          color: isSelected
              ? AppTheme.primary.withValues(alpha: 0.04)
              : Colors.white,
          child: ListTile(
            leading: Checkbox(
              value: isSelected,
              onChanged: (value) => _toggle(item, value ?? false),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            title: Text(
              '${item['nama_produk'] ?? 'Produk'}',
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w700 : null,
              ),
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
                    size: 18,
                  ),
                ),
                Text('${item['jumlah']}'),
                IconButton(
                  onPressed: () => _changeQty(item, 1),
                  icon: const Icon(
                    Icons.add_circle_outline,
                    size: 18,
                  ),
                ),
                IconButton(
                  onPressed: () => _remove(item),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: Color(0xFFC0392B),
                  ),
                ),
              ],
            ),
          ),
        ));
      }
    }

    // Total and checkout
    children.add(const SizedBox(height: 8));
    children.add(Card(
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
            if (selectedItems.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Pilih item untuk melanjutkan',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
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
    ));

    return children;
  }

  void _toggleFarmerItems(
    List<Map<String, dynamic>> items,
    bool value,
  ) {
    setState(() {
      for (final item in items) {
        final id = int.tryParse('${item['id']}') ?? 0;
        if (id == 0) continue;
        if (value) {
          _selected.add(id);
        } else {
          _selected.remove(id);
        }
      }
    });
  }

  Future<void> _checkout(List<Map<String, dynamic>> selectedItems) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(selectedItems: selectedItems),
      ),
    );
    if (mounted) await _reload();
  }
}