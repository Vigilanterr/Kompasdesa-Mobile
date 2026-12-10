import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../../shared/chat/chat_detail_screen.dart';
import '../cart/cart_screen.dart';
import '../farmer/farmer_store_screen.dart';
import '../checkout/checkout_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final int id;
  const ProductDetailScreen({super.key, required this.id});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<Map<String, dynamic>> _future = _load();
  final _qty = TextEditingController(text: '1');
  int _photoIndex = 0;

  List<String> _productPhotos(Map<String, dynamic> product) {
    final photos = <String>[];
    final main = product['foto_produk']?.toString() ?? '';
    if (main.isNotEmpty) photos.add(main);
    final extra = product['foto_tambahan'];
    if (extra is List) {
      photos.addAll(
        extra.map((e) => e.toString()).where((e) => e.isNotEmpty),
      );
    }
    return photos;
  }

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() async {
    final product = await Api.product(widget.id);
    final reviews = await Api.reviews(productId: widget.id);
    return {'product': product, 'reviews': reviews};
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  int? _validatedQuantity(Map<String, dynamic> product) {
    final quantity = int.tryParse(_qty.text.trim());
    if (quantity == null || quantity < 1) {
      showMessage(context, 'Jumlah minimal 1', error: true);
      return null;
    }
    final stock = num.tryParse('${product['stok'] ?? ''}');
    if (product['status']?.toString() == 'sold_out' ||
        (stock != null && stock <= 0)) {
      showMessage(context, 'Stok produk sedang habis', error: true);
      return null;
    }
    if (stock != null && quantity > stock) {
      showMessage(context, 'Jumlah melebihi stok yang tersedia', error: true);
      return null;
    }
    return quantity;
  }

  Future<void> _addToCart(Map<String, dynamic> product) async {
    final quantity = _validatedQuantity(product);
    if (quantity == null) return;
    final ok = await runAction(
      context,
      () => Api.addToCart(widget.id, quantity),
      success: 'Masuk keranjang',
    );
    if (ok) _reload();
  }

  Future<void> _buyNow(Map<String, dynamic> product) async {
    final quantity = _validatedQuantity(product);
    if (quantity == null) return;
    try {
      await Api.addToCart(widget.id, quantity);
      final cart = await Api.cart();
      final items = List<dynamic>.from(cart['items'] ?? []);
      Map<String, dynamic>? selectedItem;

      for (final raw in items) {
        if (raw is! Map) continue;
        final item = Map<String, dynamic>.from(raw);
        final nestedProduct = item['product'] is Map
            ? Map<String, dynamic>.from(item['product'] as Map)
            : <String, dynamic>{};
        final productId = int.tryParse(
          '${item['product_id'] ?? item['produk_id'] ?? item['id_produk'] ?? nestedProduct['id'] ?? ''}',
        );
        if (productId == widget.id) {
          selectedItem = item;
          break;
        }
      }

      if (!mounted) return;
      final cartItemId = int.tryParse('${selectedItem?['id'] ?? ''}');
      if (selectedItem == null || cartItemId == null) {
        showMessage(
          context,
          'Produk masuk keranjang. Silakan pilih item tersebut untuk checkout.',
        );
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CartScreen()),
        );
        return;
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CheckoutScreen(selectedItems: [selectedItem!]),
        ),
      );
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    }
  }

  Future<void> _openChat(Map<String, dynamic> product) async {
    final farmerId = int.tryParse('${product['farmer_id']}');
    if (farmerId == null || farmerId <= 0) return;
    try {
      final chat = await Api.startChatWithFarmer(farmerId);
      final roomId = int.tryParse('${chat['id']}');
      if (roomId == null || !mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            roomId: roomId,
            title: '${product['farmer_nama'] ?? 'Chat petani'}',
            product: product,
          ),
        ),
      );
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: true,
    appBar: AppBar(
      title: const Text('Detail komoditas'),
      actions: [
        CartIconButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CartScreen()),
          ),
        ),
        NotificationButton(),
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
        final product = Map<String, dynamic>.from(snapshot.data!['product']);
        final reviewData = Map<String, dynamic>.from(snapshot.data!['reviews']);
        final reviews = List<dynamic>.from(reviewData['reviews']);
        final photos = _productPhotos(product);
        final photo = photos.isEmpty
            ? null
            : photos[_photoIndex.clamp(0, photos.length - 1)];
        final stock = num.tryParse('${product['stok'] ?? ''}');
        final canPurchase = product['status']?.toString() != 'sold_out' &&
            (stock == null || stock > 0);
        return Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _reload,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
              ClipRRect(
                borderRadius: AppTheme.cardRadius,
                child: AspectRatio(
                  aspectRatio: 1.3,
                  child: photo != null && photo.isNotEmpty
                      ? Hero(
                          tag: 'product-${product['id']}',
                          child: Image.network(
                            photo,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
                          ),
                        )
                      : const _PhotoPlaceholder(),
                ),
              ),
              if (photos.length > 1) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 62,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: photos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final active = index == _photoIndex;
                      return GestureDetector(
                        onTap: () => setState(() => _photoIndex = index),
                        child: Container(
                          width: 62,
                          decoration: BoxDecoration(
                            borderRadius: AppTheme.radius,
                            border: Border.all(
                              color: active ? AppTheme.primary : AppTheme.border,
                              width: active ? 2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.network(
                            photos[index],
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const _PhotoPlaceholder(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${product['nama_produk'] ?? 'Komoditas'}',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  StatusChip(status: product['status']?.toString()),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                rupiah(product['harga']),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
              Text(
                'Stok ${angka(product['stok'])} ${product['satuan'] ?? 'unit'}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              if (product['rating_rata_rata'] != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star, color: AppTheme.gold, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${product['rating_rata_rata']} (${product['jumlah_ulasan'] ?? 0} ulasan)',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 6),
                Text(
                  'Belum ada rating',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                '${product['deskripsi'] ?? 'Belum ada deskripsi.'}',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              if (product['farmer_nama'] != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            UserAvatar(
                              name: '${product['farmer_nama'] ?? 'Petani'}',
                              radius: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${product['farmer_nama'] ?? 'Petani'}',
                                    style: const TextStyle(fontWeight: FontWeight.w800),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Petani',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(40),
                                ),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => FarmerStoreScreen(
                                      farmerId:
                                          int.tryParse('${product['farmer_id']}') ?? 0,
                                    ),
                                  ),
                                ),
                                icon: const Icon(Icons.store_outlined, size: 18),
                                label: const Text('Lihat toko'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(40),
                                ),
                                onPressed: () => _openChat(product),
                                icon: const Icon(Icons.chat_outlined, size: 18),
                                label: const Text('Chat'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              TextField(
                controller: _qty,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Jumlah (${product['satuan'] ?? 'unit'})',
                ),
              ),
              const Divider(height: 24),
              // Ulasan
              SectionHeader(title: 'Ulasan (${reviews.length})'),
              if (reviews.isEmpty)
                const Text(
                  'Belum ada ulasan.',
                  style: TextStyle(color: AppTheme.textSecondary),
                )
              else ...reviews.map((raw) {
                final r = Map<String, dynamic>.from(raw);
                final photos = List<dynamic>.from(r['foto_urls'] ?? []);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              color: AppTheme.gold,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text('${r['rating'] ?? 0}/5'),
                            const SizedBox(width: 8),
                            Text(
                              '${r['buyer_nama'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if ('${r['komentar'] ?? ''}'.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('${r['komentar']}'),
                          ),
                        if (photos.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: photos
                                  .map(
                                    (url) => ClipRRect(
                                      borderRadius: AppTheme.radius,
                                      child: Image.network(
                                        '$url',
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          width: 56,
                                          height: 56,
                                          color: AppTheme.softBackground,
                                          child: const Icon(
                                            Icons
                                                .image_not_supported_outlined,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: canPurchase ? () => _addToCart(product) : null,
                        icon: const Icon(Icons.shopping_cart_outlined),
                        label: Text(
                          canPurchase ? 'Tambah ke keranjang' : 'Stok habis',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: canPurchase ? () => _buyNow(product) : null,
                        child: const Text('Beli sekarang'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();
  @override
  Widget build(BuildContext context) => Container(
    color: AppTheme.softBackground,
    child: const Icon(
      Icons.agriculture_outlined,
      size: 64,
      color: AppTheme.textSecondary,
    ),
  );
}