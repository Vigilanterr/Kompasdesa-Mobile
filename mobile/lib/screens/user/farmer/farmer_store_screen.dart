import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../cart/cart_screen.dart';
import '../product/product_detail_screen.dart';

class FarmerStoreScreen extends StatefulWidget {
  final int farmerId;
  const FarmerStoreScreen({super.key, required this.farmerId});

  @override
  State<FarmerStoreScreen> createState() => _FarmerStoreScreenState();
}

class _FarmerStoreScreenState extends State<FarmerStoreScreen> {
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() async {
    final profile = await Api.farmerProfile(widget.farmerId);
    final products = await Api.farmerProducts(widget.farmerId);
    final reviews = await Api.reviews(farmerId: widget.farmerId);
    return {'profile': profile, 'products': products, 'reviews': reviews};
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Toko petani'),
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
        final profile = Map<String, dynamic>.from(snapshot.data!['profile']);
        final farmer = Map<String, dynamic>.from(profile['farmer']);
        final store = Map<String, dynamic>.from(profile['farmerProfile']);
        final products = List<dynamic>.from(snapshot.data!['products']);
        final reviewData = Map<String, dynamic>.from(snapshot.data!['reviews']);
        final reviews = List<dynamic>.from(reviewData['reviews']);
        final summary = Map<String, dynamic>.from(reviewData['summary']);
        final name = farmer['nama'] ?? 'Petani';
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      UserAvatar(name: '$name', radius: 30),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$name',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (store['nama_toko'] != null)
                              Text(
                                '${store['nama_toko']}',
                                style: const TextStyle(color: AppTheme.primary),
                              ),
                            if (store['lokasi'] != null)
                              Text(
                                '${store['lokasi']}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (store['deskripsi'] != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    '${store['deskripsi']}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              if (summary['average_rating'] != null)
                Row(
                  children: [
                    const Icon(Icons.star, color: AppTheme.gold, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '${summary['average_rating']} (${summary['total_reviews'] ?? reviews.length} ulasan)',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              SectionHeader(title: 'Produk (${products.length})'),
              if (products.isEmpty)
                const EmptyView(
                  icon: Icons.inventory_2_outlined,
                  title: 'Belum ada produk',
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = Map<String, dynamic>.from(products[index]);
                    return ProductCard(
                      product: product,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(
                            id: int.tryParse('${product['id']}') ?? 0,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 18),
              SectionHeader(title: 'Ulasan'),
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
