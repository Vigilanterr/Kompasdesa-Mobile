import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import '../cart/cart_screen.dart';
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
    ]);
    final user = results[0] as Map<String, dynamic>;
    final cart = results[1] as Map<String, dynamic>;
    final orders = List<dynamic>.from(results[2]);
    final products = Map<String, dynamic>.from(results[3]);
    final categories = List<dynamic>.from(results[4]);
    return {
      'user': user,
      'cart': cart,
      'pending': orders
          .where((o) => o['status']?.toString() == 'pending')
          .length,
      'name': user['nama'] ?? 'Pembeli',
      'products': products['products'] ?? <dynamic>[],
      'categories': categories,
    };
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
    await CartCount.refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Beranda'),
      actions: [
        CartIconButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CartScreen()),
          ),
        ),
        const NotificationButton(),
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
        final data = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _greeting(
                data['name'] as String,
                data['user'] as Map<String, dynamic>,
              ),
              const SizedBox(height: 12),
              _searchBar(),
              const SizedBox(height: 12),
              _banner(),
              const SizedBox(height: 14),
              _categories(List<dynamic>.from(data['categories'])),
              const SizedBox(height: 18),
              SectionHeader(
                title: 'Produk terbaru',
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                ),
              ),
              const SizedBox(height: 8),
              _products(List<dynamic>.from(data['products'])),
              const SizedBox(height: 14),
              CartSummaryCard(
                items: List<dynamic>.from(data['cart']['items'] ?? []),
              ),
              const SizedBox(height: 14),
              _pendingOrders(data['pending'] as int),
            ],
          ),
        );
      },
    ),
  );

  Widget _greeting(String name, Map<String, dynamic> user) {
    final photo = user['profile_image']?.toString();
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
                  'Halo,',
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
                const Text(
                  'Temukan hasil panen terbaru dari petani',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchBar() => InkWell(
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
      child: const Row(
        children: [
          Icon(Icons.search_outlined, color: AppTheme.textSecondary),
          SizedBox(width: 10),
          Text(
            'Cari sayur, buah, atau hasil panen...',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ],
      ),
    ),
  );

  Widget _banner() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [AppTheme.primary, AppTheme.darkGreen],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: AppTheme.cardRadius,
    ),
    child: const Row(
      children: [
        Icon(Icons.agriculture_outlined, color: AppTheme.gold, size: 40),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Belanja langsung dari petani',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Harga transparan, hasil panen segar.',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _categories(List<dynamic> categories) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: 'Kategori'),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final c = Map<String, dynamic>.from(categories[index]);
              return ActionChip(
                label: Text('${c['nama_kategori'] ?? ''}'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SearchScreen(
                      initialCategoryId: int.tryParse('${c['id']}'),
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
        childAspectRatio: 0.9,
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

class CartSummaryCard extends StatelessWidget {
  final List<dynamic> items;
  const CartSummaryCard({required this.items, super.key});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final total = items.fold(0, (sum, item) {
      final it = Map<String, dynamic>.from(item);
      return sum +
          (num.tryParse('${it['subtotal'] ?? it['total'] ?? 0}') ?? 0).toInt();
    });
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(
              Icons.shopping_bag_outlined,
              color: AppTheme.primary,
            ),
            title: const Text('Keranjang'),
            trailing: Text(
              '${items.length} item',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                '${item['nama_produk'] ?? 'Produk'} × ${item['jumlah']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const Divider(height: 24),
          ListTile(
            title: const Text(
              'Total',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            trailing: Text(
              rupiah(total),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
