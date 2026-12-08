import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../products/add_product_screen.dart';
import '../products/edit_product_screen.dart';

class FarmerCommoditiesScreen extends StatefulWidget {
  const FarmerCommoditiesScreen({super.key});

  @override
  State<FarmerCommoditiesScreen> createState() =>
      _FarmerCommoditiesScreenState();
}

class _FarmerCommoditiesScreenState extends State<FarmerCommoditiesScreen> {
  final _search = TextEditingController();
  late Future<List<dynamic>> _future = _load();
  String _filter = 'all';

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

  List<dynamic> _filtered(List<dynamic> items) {
    final query = _search.text.trim().toLowerCase();
    return items.where((raw) {
      final item = Map<String, dynamic>.from(raw);
      final name = '${item['nama_produk'] ?? ''}'.toLowerCase();
      if (query.isNotEmpty && !name.contains(query)) return false;
      final stock = num.tryParse('${item['stok']}') ?? 0;
      switch (_filter) {
        case 'ready':
          return item['status'] == 'ready';
        case 'low':
          return stock > 0 && stock <= 10;
        case 'empty':
          return stock <= 0 || item['status'] == 'sold_out';
        default:
          return true;
      }
    }).toList();
  }

  Future<void> _openForm({Map<String, dynamic>? product}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => product == null
            ? const AddProductScreen()
            : EditProductScreen(
                id: int.tryParse('${product['id']}') ?? 0,
                product: product,
              ),
      ),
    );
    if (changed == true) _reload();
  }

  Future<void> _toggle(Map<String, dynamic> product) async {
    final id = int.tryParse('${product['id']}');
    if (id == null) return;
    final next = product['status'] == 'ready' ? 'sold_out' : 'ready';
    final ok = await runAction(
      context,
      () => Api.updateProduct(id, {'status': next}),
      success: 'Status komoditas diperbarui',
    );
    if (ok) _reload();
  }

  Future<void> _delete(Map<String, dynamic> product) async {
    final id = int.tryParse('${product['id']}');
    if (id == null) return;
    final confirmed = await confirm(
      context,
      title: 'Hapus komoditas?',
      message:
          '"${product['nama_produk'] ?? 'Komoditas'}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!confirmed) return;
    final ok = await runAction(
      context,
      () => Api.deleteProduct(id),
      success: 'Komoditas dihapus',
    );
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Komoditas'),
      actions: const [NotificationButton()],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _openForm(),
      icon: const Icon(Icons.add),
      label: const Text('Tambah'),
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
        final available = items.where((e) {
          final m = Map<String, dynamic>.from(e);
          final stock = num.tryParse('${m['stok']}') ?? 0;
          return m['status'] != 'sold_out' && stock > 0;
        }).length;
        final low = items.where((e) {
          final m = Map<String, dynamic>.from(e);
          final stock = num.tryParse('${m['stok']}') ?? 0;
          return m['status'] != 'sold_out' && stock > 0 && stock <= 10;
        }).length;
        final filtered = _filtered(items);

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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: _StockStatCard(
                      label: 'Total Tersedia',
                      value: available,
                      icon: Icons.eco_outlined,
                      tint: const Color(0xFF025246),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StockStatCard(
                      label: 'Stok Menipis',
                      value: low,
                      icon: Icons.warning_amber_outlined,
                      tint: const Color(0xFF8A6D0B),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: const [
                  ('all', 'Semua'),
                  ('ready', 'Tersedia'),
                  ('low', 'Stok menipis'),
                  ('empty', 'Habis'),
                ].map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(item.$2),
                      selected: _filter == item.$1,
                      onSelected: (_) => setState(() => _filter = item.$1),
                    ),
                  );
                }).toList(),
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
                            icon: Icons.inventory_2_outlined,
                            title: 'Belum ada komoditas',
                            subtitle:
                                'Tambahkan hasil panen agar terlihat pembeli.',
                          ),
                        ],
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                        itemCount: filtered.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.64,
                            ),
                        itemBuilder: (context, index) =>
                            _card(Map<String, dynamic>.from(filtered[index])),
                      ),
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _card(Map<String, dynamic> product) {
    final stock = num.tryParse('${product['stok']}') ?? 0;
    final photo = '${product['foto_produk'] ?? ''}';
    final quality = '${product['quality'] ?? ''}';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppTheme.cardRadius,
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 1.35,
                child: photo.isNotEmpty
                    ? Image.network(
                        photo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _placeholder(),
                      )
                    : _placeholder(),
              ),
              Positioned(
                top: 6,
                left: 6,
                child: StatusChip(status: '${product['status']}'),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: PopupMenuButton<String>(
                  color: Colors.white,
                  icon: const Icon(Icons.more_vert, size: 18),
                  onSelected: (value) {
                    if (value == 'edit') _openForm(product: product);
                    if (value == 'toggle') _toggle(product);
                    if (value == 'delete') _delete(product);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Ubah')),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(
                        product['status'] == 'ready'
                            ? 'Tandai habis'
                            : 'Tandai tersedia',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Hapus',
                        style: TextStyle(color: Color(0xFFC0392B)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${product['nama_produk'] ?? 'Komoditas'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${rupiah(product['harga'])} / ${product['satuan'] ?? 'unit'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                  if (quality.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        quality,
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Row(
                    children: [
                      Icon(
                        stock <= 10
                            ? Icons.warning_amber_outlined
                            : Icons.inventory_2_outlined,
                        size: 13,
                        color: stock <= 10
                            ? const Color(0xFF9A6B0B)
                            : AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          'Stok ${angka(stock)} ${product['satuan'] ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: stock <= 10
                                ? const Color(0xFF9A6B0B)
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    height: 30,
                    child: OutlinedButton(
                      onPressed: () => _openForm(product: product),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size.fromHeight(30),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Kelola'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() => Container(
    color: AppTheme.primarySoft,
    child: const Center(
      child: Icon(
        Icons.agriculture_outlined,
        size: 34,
        color: AppTheme.textSecondary,
      ),
    ),
  );
}

class _StockStatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color tint;

  const _StockStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final bg = tint.withValues(alpha: 0.07);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppTheme.cardRadius,
        border: Border.all(color: AppTheme.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: tint, size: 17),
            ),
            const SizedBox(height: 10),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
