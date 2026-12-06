import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../shared/chat/chats_screen.dart';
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
    final unreadChat = chats.fold<int>(
      0,
      (sum, c) =>
          sum +
          ((num.tryParse(
                    '${Map<String, dynamic>.from(c)['unread_count'] ?? 0}',
                  ) ??
                  0)
              .toInt()),
    );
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                _greeting(l10n, data),
                const SizedBox(height: 12),
                _searchRow(l10n, data),
                const SizedBox(height: 14),
                _banner(l10n),
                const SizedBox(height: 14),
                _quickAccess(l10n),
                const SizedBox(height: 18),
                _categories(l10n, List<dynamic>.from(data['categories'])),
                const SizedBox(height: 18),
                SectionHeader(
                  title: l10n.home_latestHarvest,
                  actionLabel: l10n.home_viewAll,
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SearchScreen()),
                  ),
                ),
                const SizedBox(height: 8),
                _products(List<dynamic>.from(data['products'])),
                if ((data['recommended'] as List<dynamic>).isNotEmpty) ...[
                  const SizedBox(height: 18),
                  SectionHeader(
                    title: l10n.home_recommended,
                    actionLabel: l10n.home_viewAll,
                    onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SearchScreen()),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _products(List<dynamic>.from(data['recommended'])),
                ],
                const SizedBox(height: 14),
                _pilihanPetani(l10n, List<dynamic>.from(data['farmers'])),
                const SizedBox(height: 14),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkGreen,
        borderRadius: AppTheme.cardRadius,
      ),
      child: Row(
        children: [
          UserAvatar(imageUrl: photo, name: name, radius: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.home_greeting},',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 13,
                  ),
                ),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  l10n.home_subtitle,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchRow(AppLocalizations l10n, Map<String, dynamic> data) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
            borderRadius: AppTheme.radius,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: AppTheme.radius,
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_outlined,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.home_searchHint,
                      style: const TextStyle(color: AppTheme.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _iconButton(
          l10n.nav_chat,
          Icons.chat_bubble_outlined,
          data['unreadChat'] as int,
          () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatsScreen()),
            );
            if (mounted) _reload();
          },
        ),
        const SizedBox(width: 8),
        CartIconButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CartScreen()),
          ),
        ),
      ],
    );
  }

  Widget _iconButton(
    String tooltip,
    IconData icon,
    int badge,
    VoidCallback onTap,
  ) {
    return Badge(
      isLabelVisible: badge > 0,
      label: Text(badge > 99 ? '99+' : '$badge'),
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon),
        tooltip: tooltip,
        constraints: const BoxConstraints(),
        padding: EdgeInsets.zero,
        iconSize: 22,
      ),
    );
  }

  Widget _banner(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: AppTheme.cardRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.agriculture_outlined,
                  color: AppTheme.gold,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.home_bannerTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.home_bannerDesc,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
            icon: const Icon(Icons.explore_outlined, size: 16),
            label: Text(l10n.home_quickExplore),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: AppTheme.primary,
              minimumSize: const Size.fromHeight(36),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickAccess(AppLocalizations l10n) {
    final items = [
      _QuickAccessItem(
        l10n.home_quickExplore,
        Icons.storefront_outlined,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SearchScreen()),
        ),
      ),
      _QuickAccessItem(
        l10n.home_quickFarmer,
        Icons.person_search_outlined,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FarmersScreen()),
        ),
      ),
      _QuickAccessItem(
        l10n.home_quickOrders,
        Icons.receipt_long_outlined,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const UserOrdersScreen()),
        ),
      ),
      _QuickAccessItem(
        l10n.home_quickNegotiation,
        Icons.handshake_outlined,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NegotiationsScreen()),
        ),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: l10n.home_quickAccess,
          actionLabel: null,
          onAction: null,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: InkWell(
                  onTap: item.onTap,
                  borderRadius: AppTheme.cardRadius,
                  child: SizedBox(
                    width: 88,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            item.icon,
                            color: AppTheme.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
            MaterialPageRoute(builder: (_) => const SearchScreen()),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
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
                child: SizedBox(
                  width: 78,
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _categoryIcon(name),
                          color: AppTheme.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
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
    if (n.contains('umbi')) return Icons.grass_outlined;
    return Icons.category_outlined;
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
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.86,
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
        const SizedBox(height: 8),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: farmers.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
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
                    width: 120,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              UserAvatar(
                                name: '${f['nama'] ?? 'Petani'}',
                                radius: 28,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${f['nama'] ?? 'Petani'}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.storefront_outlined,
                                size: 16,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Lihat toko',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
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

class _QuickAccessItem {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  _QuickAccessItem(this.label, this.icon, this.onTap);
}
