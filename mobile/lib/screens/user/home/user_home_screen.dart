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
  static const _fixedCategories = [
    'Semua',
    'Sayuran',
    'Buah-buahan',
    'Umbi-umbian',
    'Rempah-rempah',
    'Biji-bijian',
    'Beras dan Serealia',
    'Kacang-kacangan',
    'Hasil Perkebunan',
    'Hasil Peternakan',
    'Hasil Perikanan',
    'Hasil Olahan Pangan',
    'Tanaman Pangan',
    'Bumbu Dapur',
    'Lainnya',
  ];

  late Future<Map<String, dynamic>> _future = _loadBase();
  String _selectedCategory = 'Semua';
  List<dynamic> _apiCategories = [];
  List<dynamic> _products = [];
  bool _loadingProducts = true;
  String? _productsError;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<Map<String, dynamic>> _loadBase() async {
    final results = await Future.wait<dynamic>([
      Api.orders().catchError((_) => <dynamic>[]),
      Api.categories().catchError((_) => <dynamic>[]),
      Api.farmers().catchError((_) => <dynamic>[]),
      Api.chats().catchError((_) => <dynamic>[]),
      Api.productPage(
        sort: 'price_asc',
        limit: 8,
      ).catchError((_) => <String, dynamic>{'products': <dynamic>[]}),
    ]);
    final orders = List<dynamic>.from(results[0]);
    final categories = List<dynamic>.from(results[1]);
    final farmers = List<dynamic>.from(results[2]);
    final chats = List<dynamic>.from(results[3]);
    final recommended = Map<String, dynamic>.from(results[4]);
    final unreadChat = chats.fold<int>(
      0,
      (sum, c) =>
          sum +
          (num.tryParse('${Map<String, dynamic>.from(c)['unread_count'] ?? 0}') ??
                  0)
              .toInt(),
    );
    _apiCategories = categories;
    return {
      'pending': orders.where((o) => o['status']?.toString() == 'pending').length,
      'categories': categories,
      'farmers': farmers.take(4).toList(),
      'unreadChat': unreadChat,
      'recommended': List<dynamic>.from(recommended['products'] ?? []),
    };
  }

  String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  int? _resolveCategoryId(String name) {
    final target = _norm(name);
    for (final raw in _apiCategories) {
      final c = Map<String, dynamic>.from(raw);
      final n = _norm('${c['nama_kategori'] ?? ''}');
      if (n == target || n.contains(target) || target.contains(n)) {
        return int.tryParse('${c['id']}');
      }
    }
    return null;
  }

  bool _matchesCategory(Map<String, dynamic> product, String name) {
    if (name == 'Semua') return true;
    final target = _norm(name);
    // try common category name fields
    final candidates = [
      product['nama_kategori'],
      product['category_name'],
      product['kategori'],
      (product['category'] is Map) ? (product['category']['nama_kategori']) : null,
      (product['category'] is Map) ? (product['category']['name']) : null,
    ];
    for (final c in candidates) {
      final n = _norm('${c ?? ''}');
      if (n.isEmpty) continue;
      if (n == target || n.contains(target) || target.contains(n)) return true;
    }
    return false;
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loadingProducts = true;
      _productsError = null;
    });
    try {
      if (_selectedCategory != 'Semua' && _apiCategories.isEmpty) {
        _apiCategories = await Api.categories().catchError((_) => <dynamic>[]);
      }
      final catId =
          _selectedCategory == 'Semua' ? null : _resolveCategoryId(_selectedCategory);
      final res = await Api.productPage(
        sort: 'newest',
        limit: _selectedCategory == 'Semua' ? 8 : 50,
        categoryId: catId,
      );
      var items = List<dynamic>.from(res['products'] ?? []);
      // Jika backend sudah menerima filter (catId), percaya hasilnya.
      // Jika tidak (catId null karena nama tidak cocok dengan backend), filter client-side
      // hanya jika produk membawa sinyal kategori agar tidak memalsukan hasil kosong.
      if (_selectedCategory != 'Semua' && catId == null) {
        final hasCategorySignal = items.any((p) {
          final m = Map<String, dynamic>.from(p);
          return [
            m['nama_kategori'],
            m['category_name'],
            m['kategori'],
            (m['category'] is Map) ? (m['category']['nama_kategori']) : null,
          ].any((v) => '${v ?? ''}'.trim().isNotEmpty);
        });
        if (hasCategorySignal) {
          items = items
              .where(
                (p) =>
                    _matchesCategory(Map<String, dynamic>.from(p), _selectedCategory),
              )
              .toList();
        }
      }
      if (!mounted) return;
      setState(() {
        _products = items;
        _loadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _productsError = e.toString();
        _loadingProducts = false;
      });
    }
  }

  Future<void> _reload() async {
    setState(() => _future = _loadBase());
    await _future;
    await Future.wait([_loadProducts(), CartCount.refresh()]);
  }

  void _selectCategory(String name) {
    if (_selectedCategory == name) return;
    setState(() => _selectedCategory = name);
    _loadProducts();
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _searchAndActions(l10n, data['unreadChat'] as int? ?? 0),
                const SizedBox(height: 16),
                _categories(l10n),
                const SizedBox(height: 16),
                _productsSection(l10n, data),
                const SizedBox(height: 20),
                _pilihanPetani(l10n, List<dynamic>.from(data['farmers'])),
                const SizedBox(height: 20),
                _pendingOrders(data['pending'] as int),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _searchAndActions(AppLocalizations l10n, int unreadChat) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: AppTheme.softBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: TextField(
              textInputAction: TextInputAction.search,
              onSubmitted: (query) {
                final value = query.trim();
                if (value.isEmpty) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SearchScreen(initialQuery: value),
                  ),
                );
              },
              decoration: InputDecoration(
                hintText: l10n.home_searchHint,
                hintStyle: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
                border: InputBorder.none,
                isDense: true,
                prefixIcon: const Icon(
                  Icons.search_outlined,
                  color: AppTheme.textSecondary,
                  size: 20,
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
              ),
              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _headerAction(
          icon: Icons.shopping_cart_outlined,
          tooltip: 'Keranjang',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CartScreen()),
          ),
        ),
        const SizedBox(width: 8),
        _headerAction(
          icon: Icons.chat_bubble_outline_rounded,
          tooltip: 'Chat',
          badgeCount: unreadChat,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => NegotiationsScreen()),
          ),
        ),
      ],
    );
  }

  Widget _headerAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    int badgeCount = 0,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppTheme.softBackground,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(icon, color: AppTheme.primary, size: 22),
                if (badgeCount > 0)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.darkGreen,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.softBackground, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _categories(AppLocalizations l10n) {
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
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _fixedCategories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final name = _fixedCategories[index];
              final selected = _selectedCategory == name;
              return _CategoryPill(
                label: name,
                selected: selected,
                onTap: () => _selectCategory(name),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _productsSection(AppLocalizations l10n, Map<String, dynamic> data) {
    final isAll = _selectedCategory == 'Semua';
    final title = isAll ? l10n.home_latestHarvest : _selectedCategory;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          actionLabel: l10n.home_viewAll,
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SearchScreen(
                initialCategoryId:
                    isAll ? null : _resolveCategoryId(_selectedCategory),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _buildProductsBody(isAll, data),
        ),
      ],
    );
  }

  Widget _buildProductsBody(bool isAll, Map<String, dynamic> data) {
    if (_loadingProducts) {
      return const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: AppTheme.primary),
          ),
        ),
      );
    }
    if (_productsError != null) {
      return Padding(
        key: const ValueKey('error'),
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: ErrorView(error: _productsError!, onRetry: _loadProducts),
      );
    }
    if (_products.isEmpty) {
      return EmptyView(
        key: const ValueKey('empty'),
        icon: Icons.inventory_2_outlined,
        title: isAll ? 'Belum ada produk' : 'Belum ada produk di kategori ini',
        subtitle: isAll
            ? 'Produk petani akan tampil di sini.'
            : 'Coba pilih kategori lain atau lihat semua produk.',
        actionLabel: isAll ? null : 'Lihat semua',
        onAction: isAll ? null : () => _selectCategory('Semua'),
      );
    }

    final latestIds = _products.map((p) => '${Map<String, dynamic>.from(p)['id']}').toSet();
    final recommended = isAll
        ? List<dynamic>.from(data['recommended'] ?? [])
            .where((p) => !latestIds.contains('${Map<String, dynamic>.from(p)['id']}'))
            .take(6)
            .toList()
        : <dynamic>[];

    return Column(
      key: ValueKey('products-$_selectedCategory-${_products.length}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _productsGrid(_products),
        if (recommended.isNotEmpty) ...[
          const SizedBox(height: 20),
          SectionHeader(
            title: AppLocalizations.of(context).home_recommended,
            actionLabel: AppLocalizations.of(context).home_viewAll,
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SearchScreen()),
            ),
          ),
          const SizedBox(height: 6),
          _productsGrid(recommended),
        ],
      ],
    );
  }

  Widget _productsGrid(List<dynamic> products) {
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
                    MaterialPageRoute(builder: (_) => FarmerStoreScreen(farmerId: id)),
                  ),
                  borderRadius: AppTheme.cardRadius,
                  child: SizedBox(
                    width: 100,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UserAvatar(name: '${f['nama'] ?? 'Petani'}', radius: 26),
                        const SizedBox(height: 5),
                        Text(
                          '${f['nama'] ?? 'Petani'}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.storefront_outlined, size: 12, color: AppTheme.textSecondary),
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
            leading: const Icon(Icons.schedule_outlined, color: AppTheme.primary),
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

class _CategoryPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Kategori $label',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppTheme.primary : AppTheme.border),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppTheme.textPrimary,
                  height: 1.1,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
