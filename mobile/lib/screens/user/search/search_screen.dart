import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../cart/cart_screen.dart';
import '../../../widgets/shared/notification_button.dart';
import '../product/product_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  final String? initialQuery;
  final int? initialCategoryId;

  const SearchScreen({super.key, this.initialQuery, this.initialCategoryId});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  final _location = TextEditingController();
  late Future<Map<String, dynamic>> _future = Api.productPage();
  List<dynamic> _categories = [];
  int? _categoryId;
  String _sort = 'newest';
  RangeValues _priceRange = const RangeValues(0, 50000000);
  bool _inStockOnly = false;

  @override
  void initState() {
    super.initState();
    _query.text = widget.initialQuery ?? '';
    _categoryId = widget.initialCategoryId;
    Api.categories()
        .then((value) {
          if (mounted) setState(() => _categories = value);
        })
        .catchError((_) {});
    _search();
  }

  @override
  void dispose() {
    _query.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() {
      _future = Api.productPage(
        search: _query.text.trim().isEmpty ? null : _query.text.trim(),
        categoryId: _categoryId,
        location: _location.text.trim().isEmpty ? null : _location.text.trim(),
        minPrice: _priceRange.start > 0 ? _priceRange.start : null,
        maxPrice: _priceRange.end < 50000000 ? _priceRange.end : null,
        status: _inStockOnly ? 'ready' : null,
        sort: _sort,
      );
    });
  }

  Future<void> _resetFilters() async {
    setState(() {
      _query.clear();
      _categoryId = null;
      _location.clear();
      _priceRange = const RangeValues(0, 50000000);
      _inStockOnly = false;
      _sort = 'newest';
    });
    _search();
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _FilterSheet(
        categories: _categories,
        categoryId: _categoryId,
        sort: _sort,
        range: _priceRange,
        location: _location.text,
        inStockOnly: _inStockOnly,
      ),
    );
    if (result == null) return;
    if (result['reset'] == true) {
      _resetFilters();
      return;
    }
    setState(() {
      _categoryId = result['categoryId'] as int?;
      _sort = result['sort'] as String;
      _priceRange = result['range'] as RangeValues;
      _location.text = result['location'] as String? ?? '';
      _inStockOnly = result['inStockOnly'] as bool? ?? false;
    });
    _search();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Cari komoditas'),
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
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _query,
            onSubmitted: (_) => _search(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari nama produk...',
              prefixIcon: const Icon(Icons.search_outlined),
              suffixIcon: IconButton(
                onPressed: _search,
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
        ),
        if (_categories.isNotEmpty)
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return FilterChip(
                    label: const Text('Filter'),
                    selected:
                        _categoryId != null ||
                        _priceRange.start > 0 ||
                        _priceRange.end < 50000000,
                    onSelected: (_) => _openFilters(),
                  );
                }
                final c = Map<String, dynamic>.from(_categories[index - 1]);
                final id = int.tryParse('${c['id']}');
                return FilterChip(
                  label: Text('${c['nama_kategori'] ?? ''}'),
                  selected: _categoryId == id,
                  onSelected: (_) {
                    setState(() => _categoryId = _categoryId == id ? null : id);
                    _search();
                  },
                );
              },
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _search,
            child: FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _search);
                }
                final products = List<dynamic>.from(snapshot.data!['products']);
                if (products.isEmpty) {
                  return const EmptyView(
                    icon: Icons.search_off,
                    title: 'Produk tidak ditemukan',
                    subtitle: 'Coba kata kunci atau filter lain.',
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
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
                );
              },
            ),
          ),
        ),
      ],
    ),
  );
}

class _FilterSheet extends StatefulWidget {
  final List<dynamic> categories;
  final int? categoryId;
  final String sort;
  final RangeValues range;
  final String location;
  final bool inStockOnly;

  const _FilterSheet({
    required this.categories,
    required this.categoryId,
    required this.sort,
    required this.range,
    required this.location,
    required this.inStockOnly,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late int? _categoryId = widget.categoryId;
  late String _sort = widget.sort;
  late RangeValues _range = widget.range;
  late final TextEditingController _location = TextEditingController(
    text: widget.location,
  );
  late bool _inStockOnly = widget.inStockOnly;

  static const _sorts = [
    ('newest', 'Terbaru'),
    ('price_asc', 'Harga termurah'),
    ('price_desc', 'Harga tertinggi'),
    ('rating', 'Rating tertinggi'),
  ];

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        const Text(
          'Filter & urutan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: _sorts
              .map(
                (s) => ChoiceChip(
                  label: Text(s.$2),
                  selected: _sort == s.$1,
                  onSelected: (_) => setState(() => _sort = s.$1),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),
        const Text('Kategori', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Semua'),
              selected: _categoryId == null,
              onSelected: (_) => setState(() => _categoryId = null),
            ),
            ...widget.categories.map((raw) {
              final c = Map<String, dynamic>.from(raw);
              final id = int.tryParse('${c['id']}');
              return ChoiceChip(
                label: Text('${c['nama_kategori'] ?? ''}'),
                selected: _categoryId == id,
                onSelected: (_) => setState(() => _categoryId = id),
              );
            }),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Rentang harga',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        RangeSlider(
          values: _range,
          min: 0,
          max: 50000000,
          divisions: 50,
          labels: RangeLabels(rupiah(_range.start), rupiah(_range.end)),
          onChanged: (value) => setState(() => _range = value),
        ),
        const SizedBox(height: 16),
        const Text(
          'Lokasi petani',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _location,
          decoration: const InputDecoration(
            hintText: 'Kota atau alamat petani',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          value: _inStockOnly,
          onChanged: (value) => setState(() => _inStockOnly = value),
          title: const Text('Hanya yang tersedia'),
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, {'reset': true}),
                child: const Text('Reset'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(context, {
                  'categoryId': _categoryId,
                  'sort': _sort,
                  'range': _range,
                  'location': _location.text,
                  'inStockOnly': _inStockOnly,
                }),
                child: const Text('Terapkan'),
              ),
            ),
          ],
        ),
        ],
      ),
    ),
  );
}
