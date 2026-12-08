import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../shared/negotiation/negotiations_screen.dart';
import '../cart/cart_screen.dart';
import '../farmer/farmer_store_screen.dart';
import '../farmer/farmers_screen.dart';
import '../orders/user_orders_screen.dart';
import '../product/product_detail_screen.dart';
import '../search/search_screen.dart';

class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});
  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() async {
    final results = await Future.wait<dynamic>([
      Api.profile().catchError((_) => <String, dynamic>{}),
      Api.cart().catchError((_) => <String, dynamic>{}),
      Api.orders().catchError((_) => <dynamic>[]),
      Api.productPage(
        sort: 'newest',
        limit: 8,
      ).catchError((_) => <String, dynamic>{'products': <dynamic>[]}),
      Api.categories().catchError((_) => <dynamic>[]),
      Api.farmers().catchError((_) => <dynamic>[]),
      Api.productPage(
        sort: 'price_asc',
        limit: 8,
      ).catchError((_) => <String, dynamic>{'products': <dynamic>[]}),
      Api.chats().catchError((_) => <dynamic>[]),
    ]);
    final user = Map<String, dynamic>.from(results[0]);
    final cart = Map<String, dynamic>.from(results[1]);
    final orders = List<dynamic>.from(results[2]);
    final products = Map<String, dynamic>.from(results[3]);
    final categories = List<dynamic>.from(results[4]);
    final farmers = List<dynamic>.from(results[5]);
    final recommended = Map<String, dynamic>.from(results[6]);
    final chats = List<dynamic>.from(results[7]);
    final latest = List<dynamic>.from(products['products'] ?? []);
    final latestIds = latest.map((p) => '${p['id']}').toSet();
    final recommendations = List<dynamic>.from(recommended['products'] ?? [])
        .where((p) => !latestIds.contains('${p['id']}'))
        .take(6)
        .toList();
    final unreadChat = chats.fold<int>(0, (sum, c) => sum +
        (num.tryParse('${Map<String, dynamic>.from(c)['unread_count'] ?? 0}') ?? 0)
            .toInt());
    return {
      'user': user,
      'cart': cart,
      'pending': orders
          .where((o) => o['status']?.toString() == 'pending')
          .length,
      'name': user['nama'] ?? 'Pembeli',
      'products': latest,
      'recommended': recommendations,
      'categories': categories,
      'farmers': farmers.take(4).toList(),
      'unreadChat': unreadChat,
    };
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
    await CartCount.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      extendBody: true,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }
          final data = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                _greeting(l10n, data),
                const SizedBox(height: 8),
                _searchAndCart(l10n),
                const SizedBox(height: 6),
                _categories(l10n, List<dynamic>.from(data['categories'])),
                const SizedBox(height: 6),
                _latestSection(l10n, data),
                const SizedBox(height: 12),
                _recommendedSection(l10n, data),
                const SizedBox(height: 12),
                _pilihanPetani(l10n, List<dynamic>.from(data['farmers'])),
                const SizedBox(height: 12),
                _pendingOrders(data['pending'] as int),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _greeting(AppLocalizations l10n, Map<String, dynamic> data) {
    final user = Map<String, dynamic>.from(data['user'] ?? {});
    final photo = user['profile_image']?.toString();
    final name = '${user['nama'] ?? data['name'] ?? 'Pembeli'}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.darkGreen,
        borderRadius: AppTheme.cardRadius,
      ),
      child: Row(
        children: [
          UserAvatar(imageUrl: photo, name: name, radius: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.home_greeting},',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.home_subtitle,
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchAndCart(AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.softBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              onSubmitted: (query) {
                if (query.trim().isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SearchScreen(
                        initialQuery: query.trim(),
                      ),
                    ),
                  );
                }
              },
              decoration: InputDecoration(
                hintText: l10n.home_searchHint,
                border: InputBorder.none,
                icon: const Icon(Icons.search_outlined,
                    color: AppTheme.textSecondary, size: 18),
              ),
              style: const TextStyle(color: AppTheme.textPrimary),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: AppTheme.cardRadius,
          ),
          child: IconButton(
            icon: const Icon(
              Icons.shopping_cart_outlined,
              color: Colors.white,
              size: 24,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CartScreen()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _categories(AppLocalizations l10n, List<dynamic> categories) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: l10n.home_category,
          actionLabel: l10n.home_viewAll,
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SearchScreen()),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final c = Map<String, dynamic>.from(categories[index]);
              final name = '${c['nama_kategori'] ?? ''}';
              return InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SearchScreen(
                      initialCategoryId: int.tryParse('${c['id']}'),
                    ),
                  ),
                ),
                borderRadius: AppTheme.radius,
                child: Container(
                  width: 64,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _categoryIcon(name),
                        color: AppTheme.primary,
                        size: 20,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  IconData _categoryIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('sayur')) return Icons.eco_outlined;
    if (n.contains('buah')) return Icons.local_florist_outlined;
    if (n.contains('beras') || n.contains('biji')) {
      return Icons.rice_bowl_outlined;
    }
    if (n.contains('ternak') || n.contains('daging') || n.contains('telur')) {
      return Icons.pets_outlined;
    }
    if (n.contains('ikan') || n.contains('perikanan')) {
      return Icons.set_meal_outlined;
    }
    if (n.contains('bumi') || n.contains('umami')) return Icons.grass_outlined;
    return Icons.category_outlined;
  }

  Widget _latestSection(AppLocalizations l10n, Map<String, dynamic> data) {
    final products = List<dynamic>.from(data['products'] ?? []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: l10n.home_latestHarvest,
          actionLabel: l10n.home_viewAll,
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SearchScreen()),
          ),
        ),
        const SizedBox(height: 6),
        _products(products),
      ],
    );
  }

  Widget _products(List<dynamic> products) {
    if (products.isEmpty) {
      return const EmptyView(
        icon: Icons.inventory_2_outlined,
        title: 'Belum ada produk',
        subtitle: 'Produk petani akan tampil di sini.',
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.88,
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
    );
  }

  Widget _recommendedSection(AppLocalizations l10n, Map<String, dynamic> data) {
    final recommended = List<dynamic>.from(data['recommended'] ?? []);
    if (recommended.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        SectionHeader(
          title: l10n.home_recommended,
          actionLabel: l10n.home_viewAll,
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SearchScreen()),
          ),
        ),
        const SizedBox(height: 4),
        _products(recommended),
      ],
    );
  }

  Widget _pilihanPetani(AppLocalizations l10n, List<dynamic> farmers) {
    if (farmers.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: l10n.home_farmers,
          actionLabel: l10n.home_viewAll,
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const FarmersScreen()),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: farmers.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final f = Map<String, dynamic>.from(farmers[index]);
              final id = int.tryParse('${f['id']}') ?? 0;
              return Card(
                child: InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FarmerStoreScreen(farmerId: id),
                    ),
                  ),
                  borderRadius: AppTheme.cardRadius,
                  child: SizedBox(
                    width: 100,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UserAvatar(
                          name: '${f['nama'] ?? 'Petani'}',
                          radius: 26,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${f['nama'] ?? 'Petani'}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.storefront_outlined,
                              size: 12,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Lihat toko',
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _pendingOrders(int pending) => pending > 0
      ? Card(
          child: ListTile(
            leading: const Icon(
              Icons.schedule_outlined,
              color: AppTheme.primary,
            ),
            title: Text('$pending pesanan menunggu'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UserOrdersScreen()),
            ),
          ),
        )
      : const SizedBox.shrink();
}