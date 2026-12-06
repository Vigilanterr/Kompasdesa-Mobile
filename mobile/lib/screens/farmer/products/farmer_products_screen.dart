import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/shared/notification_button.dart';
import 'add_product_screen.dart';
import 'edit_product_screen.dart';

class FarmerProductsScreen extends StatefulWidget {
  const FarmerProductsScreen({super.key});

  @override
  State<FarmerProductsScreen> createState() => _FarmerProductsScreenState();
}

class _FarmerProductsScreenState extends State<FarmerProductsScreen> {
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() async {
    final user = await Api.savedUser;
    final farmerId = int.tryParse('${user?['id']}');
    final products = farmerId == null
        ? await Api.products().catchError((_) => <dynamic>[])
        : await Api.products().catchError((_) => <dynamic>[]);
    final filtered = products
        .where(
          (raw) =>
              Map<String, dynamic>.from(raw)['farmer_id']?.toString() ==
              '$farmerId',
        )
        .toList();
    return {'list': filtered, 'farmerId': farmerId};
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Produk saya'),
      actions: const [NotificationButton()],
    ),
    floatingActionButton: FloatingActionButton(
      child: const Icon(Icons.add),
      onPressed: () => _navigate((_) => const AddProductScreen()),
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
        final items = List<dynamic>.from(snapshot.data!['list']);
        if (items.isEmpty) {
          return EmptyView(
            title: 'Belum ada produk',
            subtitle: 'Tambahkan hasil panenmu agar terlihat oleh pembeli.',
            actionLabel: 'Tambah produk',
            onAction: () => _navigate((_) => const AddProductScreen()),
          );
        }
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final product = Map<String, dynamic>.from(items[index]);
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: AppTheme.cardRadius,
                  onTap: () => _navigate(
                    (_) => EditProductScreen(
                      id: int.tryParse('${product['id']}') ?? 0,
                      product: product,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Hero(
                          tag: 'product-${product['id']}',
                          child: ClipRRect(
                            borderRadius: AppTheme.radius,
                            child: product['foto_produk'] != null
                                ? Image.network(
                                    '${product['foto_produk']}',
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const _ProductImagePlaceholder(),
                                  )
                                : const _ProductImagePlaceholder(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${product['nama_produk'] ?? 'Produk'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  StatusChip(status: '${product['status']}'),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${rupiah(product['harga'])} / ${product['satuan'] ?? 'unit'} • Stok ${angka(product['stok'])}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () => _delete(product),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _toggleStatus(product),
                                    icon: Icon(
                                      product['status'] == 'ready'
                                          ? Icons.pause_circle_outline
                                          : Icons.play_circle_outline,
                                      size: 20,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    ),
  );

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  void _navigate(WidgetBuilder builder) =>
      Navigator.push(context, MaterialPageRoute(builder: builder));

  Future<void> _toggleStatus(Map<String, dynamic> product) async {
    final id = int.tryParse('${product['id']}');
    if (id == null) return;
    final next = product['status'] == 'ready' ? 'sold_out' : 'ready';
    final ok = await runAction(
      context,
      () => Api.updateProduct(id, {'status': next}),
      success: 'Status diperbarui',
    );
    if (ok) _reload();
  }

  Future<void> _delete(Map<String, dynamic> product) async {
    final id = int.tryParse('${product['id']}');
    if (id == null) return;
    final confirmed = await confirm(
      context,
      title: 'Hapus produk?',
      message:
          'Nama "${product['nama_produk'] ?? 'Produk'}" akan dihapus secara permanen.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!confirmed) return;
    final ok = await runAction(
      context,
      () => Api.deleteProduct(id),
      success: 'Produk dihapus',
    );
    if (ok) _reload();
  }
}

class _ProductImagePlaceholder extends StatelessWidget {
  const _ProductImagePlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    width: 56,
    height: 56,
    color: AppTheme.softBackground,
    child: const Icon(
      Icons.agriculture_outlined,
      color: AppTheme.textSecondary,
    ),
  );
}
