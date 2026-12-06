import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../products/edit_product_screen.dart';

class FarmerStockScreen extends StatefulWidget {
  const FarmerStockScreen({super.key});

  @override
  State<FarmerStockScreen> createState() => _FarmerStockScreenState();
}

class _FarmerStockScreenState extends State<FarmerStockScreen> {
  final _search = TextEditingController();
  late Future<List<dynamic>> _future = _load();

  Future<List<dynamic>> _load() async {
    final user = await Api.savedUser;
    final farmerId = int.tryParse('${user?['id']}');
    if (farmerId == null) return <dynamic>[];
    return Api.farmerProducts(farmerId);
  }

  void _reload() => setState(() => _future = _load());

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _editStock(Map<String, dynamic> product) async {
    final id = int.tryParse('${product['id']}');
    if (id == null) return;
    final controller = TextEditingController(text: '${product['stok'] ?? 0}');
    final value = await showDialog<num>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${product['nama_produk'] ?? 'Komoditas'}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Stok baru',
            suffixText: '${product['satuan'] ?? ''}',
          ),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppTheme.cardRadius,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              num.tryParse(controller.text.replaceAll(',', '.')),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value < 0) return;
    final ok = await runAction(
      context,
      () => Api.updateProduct(id, {'stok': value.toInt()}),
      success: 'Stok diperbarui',
    );
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Stok'),
    ),
    body: FutureBuilder<List<dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(error: snapshot.error!, onRetry: _reload);
        }
        final items = snapshot.data!;
        final query = _search.text.trim().toLowerCase();
        final filtered = items.where((raw) {
          final item = Map<String, dynamic>.from(raw);
          return query.isEmpty ||
              '${item['nama_produk'] ?? ''}'.toLowerCase().contains(query);
        }).toList();
        final empty = items
            .where(
              (e) =>
                  (num.tryParse('${Map<String, dynamic>.from(e)['stok']}') ??
                      0) <= 0,
            )
            .length;
        final low = items.where((e) {
          final stock =
              num.tryParse('${Map<String, dynamic>.from(e)['stok']}') ?? 0;
          return stock > 0 && stock <= 10;
        }).length;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Cari komoditas',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _summary(
                      'Total stok',
                      '${angka(items.fold<num>(0, (sum, e) => sum + (num.tryParse('${Map<String, dynamic>.from(e)['stok']}') ?? 0)))}',
                      AppTheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _summary('Menipis', '$low', const Color(0xFF9A6B0B)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _summary('Habis', '$empty', const Color(0xFFC0392B)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => _reload(),
                child: filtered.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 80),
                          EmptyView(
                            icon: Icons.warehouse_outlined,
                            title: 'Tidak ada komoditas',
                            subtitle: 'Tambahkan komoditas terlebih dahulu.',
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = Map<String, dynamic>.from(
                            filtered[index],
                          );
                          final stock =
                              num.tryParse('${item['stok']}') ?? 0;
                          final color = stock <= 0
                              ? const Color(0xFFC0392B)
                              : stock <= 10
                              ? const Color(0xFF9A6B0B)
                              : const Color(0xFF1B7F5A);
                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: item['foto_produk'] != null
                                    ? Image.network(
                                        '${item['foto_produk']}',
                                        width: 46,
                                        height: 46,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            _placeholder(),
                                      )
                                    : _placeholder(),
                              ),
                              title: Text(
                                '${item['nama_produk'] ?? 'Komoditas'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 8,
                                    color: color,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    stock <= 0
                                        ? 'Habis'
                                        : stock <= 10
                                        ? 'Stok menipis'
                                        : 'Stok aman',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: color,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        angka(stock),
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: color,
                                        ),
                                      ),
                                      Text(
                                        '${item['satuan'] ?? ''}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    onPressed: () => _editStock(item),
                                    icon: const Icon(Icons.edit_outlined),
                                    tooltip: 'Ubah stok',
                                  ),
                                ],
                              ),
                              onTap: () async {
                                final changed = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EditProductScreen(
                                      id:
                                          int.tryParse('${item['id']}') ?? 0,
                                      product: item,
                                    ),
                                  ),
                                );
                                if (changed == true) _reload();
                              },
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _summary(String label, String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: AppTheme.radius,
    ),
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    ),
  );

  Widget _placeholder() => Container(
    width: 46,
    height: 46,
    color: AppTheme.primarySoft,
    child: const Icon(
      Icons.agriculture_outlined,
      size: 20,
      color: AppTheme.textSecondary,
    ),
  );
}
