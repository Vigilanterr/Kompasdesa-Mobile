import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/farmer/farmer_ui.dart';
import '../../../widgets/shared/common.dart';

class FarmerReviewsScreen extends StatefulWidget {
  const FarmerReviewsScreen({super.key});

  @override
  State<FarmerReviewsScreen> createState() => _FarmerReviewsScreenState();
}

class _FarmerReviewsScreenState extends State<FarmerReviewsScreen> {
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() async {
    final user = await Api.savedUser;
    final farmerId = int.tryParse('${user?['id']}');
    if (farmerId == null) {
      return {'reviews': <dynamic>[], 'summary': <String, dynamic>{}};
    }
    return Api.reviews(farmerId: farmerId);
  }

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Ulasan'),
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
        final reviews = List<dynamic>.from(snapshot.data!['reviews'] ?? []);
        final summary = snapshot.data!['summary'] is Map
            ? Map<String, dynamic>.from(snapshot.data!['summary'])
            : <String, dynamic>{};
        final average = num.tryParse('${summary['average_rating']}') ?? 0;
        final total = num.tryParse('${summary['total_reviews']}') ?? 0;
        final distribution = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
        for (final raw in reviews) {
          final rating = int.tryParse('${Map<String, dynamic>.from(raw)['rating']}');
          if (rating != null && distribution.containsKey(rating)) {
            distribution[rating] = distribution[rating]! + 1;
          }
        }

        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: AppTheme.cardRadius,
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Column(
                      children: [
                        Text(
                          average.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primary,
                          ),
                        ),
                        Row(
                          children: List.generate(5, (index) {
                            return Icon(
                              index < average.round()
                                  ? Icons.star
                                  : Icons.star_border,
                              size: 14,
                              color: AppTheme.gold,
                            );
                          }),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${angka(total)} ulasan',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        children: [
                          for (var star = 5; star >= 1; star--)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 10,
                                    child: Text(
                                      '$star',
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.star,
                                    size: 10,
                                    color: AppTheme.gold,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: FarmerProgress(
                                      percent: total > 0
                                          ? (distribution[star]! / total) * 100
                                          : 0,
                                      color: AppTheme.gold,
                                      height: 5,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  SizedBox(
                                    width: 22,
                                    child: Text(
                                      '${distribution[star]}',
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (reviews.isEmpty)
                const EmptyView(
                  icon: Icons.star_outline,
                  title: 'Belum ada ulasan',
                  subtitle:
                      'Ulasan muncul setelah pembeli menyelesaikan pesanan.',
                )
              else
                ...reviews.map((raw) {
                  final review = Map<String, dynamic>.from(raw);
                  final rating =
                      int.tryParse('${review['rating']}') ?? 0;
                  final photos = review['foto_urls'] is List
                      ? List<dynamic>.from(review['foto_urls'])
                      : <dynamic>[];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: AppTheme.cardRadius,
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            UserAvatar(
                              imageUrl: review['buyer_image']?.toString(),
                              name: '${review['buyer_nama'] ?? 'Pembeli'}',
                              radius: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${review['buyer_nama'] ?? 'Pembeli'}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${review['nama_produk'] ?? ''} • ${tanggal(review['created_at'])}',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: List.generate(
                                5,
                                (index) => Icon(
                                  index < rating
                                      ? Icons.star
                                      : Icons.star_border,
                                  size: 13,
                                  color: AppTheme.gold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if ('${review['komentar'] ?? ''}'.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            '${review['komentar']}',
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        ],
                        if (photos.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 64,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: photos.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 6),
                              itemBuilder: (context, index) => ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  '${photos[index]}',
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 64,
                                    height: 64,
                                    color: AppTheme.primarySoft,
                                    child: const Icon(
                                      Icons.image_not_supported_outlined,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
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
