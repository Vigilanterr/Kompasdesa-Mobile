import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';

/// Pilih produk milik satu petani untuk dijadikan dasar penawaran.
class NegotiationProductPicker extends StatefulWidget {
  final int farmerId;
  const NegotiationProductPicker({super.key, required this.farmerId});

  @override
  State<NegotiationProductPicker> createState() =>
      _NegotiationProductPickerState();
}

class _NegotiationProductPickerState extends State<NegotiationProductPicker> {
  final _search = TextEditingController();
  late Future<List<dynamic>> _future = Api.farmerProducts(widget.farmerId);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() => _future = Api.farmerProducts(widget.farmerId));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pilih produk')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Cari produk petani',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (snapshot.hasError) {
                return ErrorView(error: snapshot.error!, onRetry: _reload);
              }
              final query = _search.text.trim().toLowerCase();
              final products = (snapshot.data ?? [])
                  .where(
                    (p) => '${p['nama_produk'] ?? ''}'
                        .toLowerCase()
                        .contains(query),
                  )
                  .toList();
              if (products.isEmpty) {
                return const EmptyView(
                  icon: Icons.inventory_2_outlined,
                  title: 'Produk tidak ditemukan',
                  subtitle: 'Coba kata kunci lain.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: products.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final product = Map<String, dynamic>.from(products[index]);
                  final photo = '${product['foto_produk'] ?? ''}';
                  return Card(
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: AppTheme.radius,
                        child: photo.isNotEmpty
                            ? Image.network(
                                photo,
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _thumb(),
                              )
                            : _thumb(),
                      ),
                      title: Text(
                        '${product['nama_produk'] ?? 'Produk'}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${rupiah(product['harga'])} / ${product['satuan'] ?? 'unit'} • Stok ${angka(product['stok'])}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () => Navigator.pop(context, product),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _thumb() => Container(
    width: 52,
    height: 52,
    color: AppTheme.softBackground,
    child: const Icon(
      Icons.agriculture_outlined,
      color: AppTheme.textSecondary,
    ),
  );
}
