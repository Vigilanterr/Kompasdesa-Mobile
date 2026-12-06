import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../../../screens/shared/chat/chat_detail_screen.dart';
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
  final _price = TextEditingController();
  final _message = TextEditingController();
  Map<String, dynamic>? _product;

  @override
  void initState() {
    super.initState();
    _future.then((data) {
      if (!mounted) return;
      setState(() {
        _product = Map<String, dynamic>.from(data['product']);
        _price.text = '${_product?['harga'] ?? ''}';
      });
    });
  }

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    _message.dispose();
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

  Future<void> _addToCart() async {
    final qty = int.tryParse(_qty.text) ?? 1;
    if (qty < 1) {
      showMessage(context, 'Jumlah minimal 1', error: true);
      return;
    }
    final ok = await runAction(
      context,
      () => Api.addToCart(widget.id, qty),
      success: 'Masuk keranjang',
    );
    if (ok) _reload();
  }

  Future<void> _negotiate() async {
    final price = num.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final qty = num.tryParse(_qty.text);
    if (price == null || price <= 0 || qty == null || qty < 1) {
      showMessage(context, 'Harga dan jumlah wajib diisi', error: true);
      return;
    }
    try {
      final result = await Api.createNegotiation(
        productId: widget.id,
        price: price,
        quantity: qty,
        message: _message.text.trim().isEmpty ? null : _message.text.trim(),
      );
      if (!mounted) return;
      showMessage(context, 'Penawaran terkirim');
      final response = result is Map
          ? Map<String, dynamic>.from(result)
          : <String, dynamic>{};
      final negotiation = response['negotiation'] is Map
          ? Map<String, dynamic>.from(response['negotiation'])
          : response;
      final roomId = int.tryParse('${negotiation['room_id']}');
      if (roomId != null && mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatDetailScreen(
              roomId: roomId,
              title: '${_product?['farmer_nama'] ?? 'Chat petani'}',
              product: _product,
            ),
          ),
        );
      }
      _message.clear();
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    }
  }

  Future<void> _openChat() async {
    final farmerId = int.tryParse('${_product?['farmer_id']}');
    if (farmerId == null) return;
    try {
      final chat = await Api.startChatWithFarmer(farmerId);
      final roomId = int.tryParse('${chat['id']}');
      if (roomId == null || !mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            roomId: roomId,
            title: '${_product?['farmer_nama'] ?? 'Petani'}',
            product: _product,
          ),
        ),
      );
      _reload();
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
        final photo = product['foto_produk']?.toString();
        return RefreshIndicator(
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
                            errorBuilder: (_, __, ___) =>
                                const _PhotoPlaceholder(),
                          ),
                        )
                      : const _PhotoPlaceholder(),
                ),
              ),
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
              const SizedBox(height: 8),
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
              if (product['rating_rata_rata'] != null)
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
              const SizedBox(height: 12),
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
                  child: ListTile(
                    leading: UserAvatar(name: '${product['farmer_nama']}'),
                    title: Text('${product['farmer_nama']}'),
                    subtitle: const Text('Petani'),
                    trailing: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FarmerStoreScreen(
                                farmerId:
                                    int.tryParse('${product['farmer_id']}') ??
                                    0,
                              ),
                            ),
                          ),
                          child: const Text('Lihat toko'),
                        ),
                        TextButton.icon(
                          onPressed: _openChat,
                          icon: const Icon(Icons.chat_outlined, size: 16),
                          label: const Text('Chat'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              TextField(
                controller: _qty,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Jumlah (${product['satuan'] ?? 'unit'})',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _addToCart,
                      icon: const Icon(Icons.shopping_cart_outlined),
                      label: const Text('Tambah ke keranjang'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CheckoutScreen(
                            selectedItems: [
                              {
                                'id': product['id'],
                                'nama_produk': product['nama_produk'],
                                'harga': product['harga'],
                                'satuan': product['satuan'],
                                'farmer_id': product['farmer_id'],
                                'jumlah': 1,
                                'harga_efektif': product['harga'],
                              }
                            ],
                          ),
                        ),
                      ),
                      child: const Text('Beli sekarang'),
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              const Text(
                'Ajukan negosiasi harga',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga penawaran per satuan',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _message,
                decoration: const InputDecoration(
                  labelText: 'Pesan (opsional)',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _negotiate,
                icon: const Icon(Icons.handshake_outlined),
                label: const Text('Kirim penawaran'),
              ),
              const SizedBox(height: 24),
              SectionHeader(title: 'Ulasan (${reviews.length})'),
              if (reviews.isEmpty)
                const Text(
                  'Belum ada ulasan.',
                  style: TextStyle(color: AppTheme.textSecondary),
                )
              else
                ...reviews.map((raw) {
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
                          if (photos.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: photos
                                    .map(
                                      (url) => ClipRRect(
                                        borderRadius: AppTheme.radius,
                                        child: Image.network(
                                          '$url',
                                          width: 64,
                                          height: 64,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Container(
                                            width: 64,
                                            height: 64,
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
                      ),
                    ),
                  );
                }),
            ],
          ),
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
