import 'package:flutter/material.dart';

import '../../core/app_helpers.dart';
import '../../core/app_theme.dart';
import '../../services/api.dart';
import '../shared/common.dart';

class ProductFormScreen extends StatefulWidget {
  final int? id;
  final Map<String, dynamic>? product;

  const ProductFormScreen({super.key, this.id, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  final _photo = TextEditingController();
  final _weight = TextEditingController();
  final _minPrice = TextEditingController();
  final _maxPrice = TextEditingController();
  final _fixedPrice = TextEditingController();
  final _minWeight = TextEditingController();
  final _location = TextEditingController();
  int? _categoryId;
  String _unit = 'kg';
  String _status = 'ready';
  String? _quality;
  bool _isPublished = true;
  List<dynamic> _categories = [];
  bool _loading = true;
  bool _saving = false;

  static const _units = [
    'kg',
    'ton',
    'ikat',
    'butir',
    'liter',
    'karton',
    'pcs',
  ];

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _name.text = '${product?['nama_produk'] ?? ''}';
    _description.text = '${product?['deskripsi'] ?? ''}';
    _price.text = product?['harga']?.toString() ?? '';
    _stock.text = product?['stok']?.toString() ?? '';
    final savedUnit = product?['satuan']?.toString() ?? 'kg';
    _unit = _units.contains(savedUnit) ? savedUnit : 'kg';
    _photo.text = product?['foto_produk']?.toString() ?? '';
    _weight.text = product?['berat_gram']?.toString() ?? '';
    _minPrice.text = product?['min_price']?.toString() ?? '';
    _maxPrice.text = product?['max_price']?.toString() ?? '';
    _fixedPrice.text = product?['fixed_price']?.toString() ?? '';
    _minWeight.text = product?['min_weight_for_nego']?.toString() ?? '';
    _location.text = product?['lokasi']?.toString() ?? '';
    const qualities = [
      'Premium',
      'Grade A',
      'Grade B',
      'Standar',
      'Organik',
    ];
    final savedQuality = product?['quality']?.toString();
    _quality = qualities.contains(savedQuality) ? savedQuality : null;
    final published = product?['is_published'];
    _isPublished = published == null
        ? true
        : published == true || published == 1 || published.toString() == '1';
    _categoryId = int.tryParse('${product?['category_id'] ?? ''}');
    final savedStatus = product?['status']?.toString() ?? 'ready';
    _status = savedStatus == 'sold_out' ? 'sold_out' : 'ready';
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final list = await Api.categories();
      if (!mounted) return;
      setState(() {
        _categories = list;
        final categoryIds = list
            .map((category) => int.tryParse('${category['id']}'))
            .whereType<int>()
            .toSet();
        if (_categoryId == null || !categoryIds.contains(_categoryId)) {
          _categoryId = list.isEmpty
              ? null
              : int.tryParse('${list.first['id']}');
        }
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    _photo.dispose();
    _weight.dispose();
    _minPrice.dispose();
    _maxPrice.dispose();
    _fixedPrice.dispose();
    _minWeight.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final base64 = await pickImageBase64(context);
    if (base64 == null) return;
    setState(() => _saving = true);
    try {
      final url = await Api.uploadProductPhoto(base64);
      if (!mounted) return;
      setState(() => _photo.text = url);
      showMessage(context, 'Foto berhasil diunggah');
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_photo.text.trim().isEmpty) {
      showMessage(context, 'Foto produk wajib diunggah', error: true);
      return;
    }
    setState(() => _saving = true);
    final data = <String, dynamic>{
      'nama_produk': _name.text.trim(),
      'deskripsi': _description.text.trim(),
      'harga': num.tryParse(_price.text.replaceAll(',', '.')) ?? 0,
      'stok': int.tryParse(_stock.text) ?? 0,
      'berat_gram': int.tryParse(_weight.text) ?? 0,
      'satuan': _unit,
      'foto_produk': _photo.text.trim(),
      'status': _status,
      'category_id': _categoryId,
      'is_published': _isPublished,
      if (_quality != null && _quality!.isNotEmpty) 'quality': _quality,
      if (_minPrice.text.trim().isNotEmpty)
        'min_price': num.tryParse(_minPrice.text.replaceAll(',', '.')),
      if (_maxPrice.text.trim().isNotEmpty)
        'max_price': num.tryParse(_maxPrice.text.replaceAll(',', '.')),
      if (_fixedPrice.text.trim().isNotEmpty)
        'fixed_price': num.tryParse(_fixedPrice.text.replaceAll(',', '.')),
      if (_minWeight.text.trim().isNotEmpty)
        'min_weight_for_nego': num.tryParse(
          _minWeight.text.replaceAll(',', '.'),
        ),
      if (_location.text.trim().isNotEmpty) 'lokasi': _location.text.trim(),
    };
    try {
      if (widget.id != null) {
        await Api.updateProduct(widget.id!, data);
      } else {
        await Api.createProduct(data);
      }
      if (!mounted) return;
      showMessage(
        context,
        widget.id == null ? 'Produk dibuat' : 'Produk diperbarui',
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.id == null ? 'Tambah produk' : 'Edit produk'),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: _saving || _loading ? null : _save,
          child: _saving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(widget.id == null ? 'Simpan produk' : 'Simpan perubahan'),
        ),
      ),
    ),
    body: _loading
        ? const LoadingView()
        : Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GestureDetector(
                  onTap: _pickPhoto,
                  child: Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: AppTheme.softBackground,
                      borderRadius: AppTheme.cardRadius,
                      border: Border.all(color: AppTheme.border),
                      image: _photo.text.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(_photo.text),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: _photo.text.isEmpty
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_a_photo_outlined,
                                size: 34,
                                color: AppTheme.primary,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Tap untuk unggah foto produk',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _categoryId,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: _categories.map((c) {
                    final id = int.tryParse('${c['id']}') ?? 0;
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text('${c['nama_kategori'] ?? '-'}'),
                    );
                  }).toList(),
                  validator: (value) => value == null ? 'Pilih kategori' : null,
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Nama produk'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama wajib diisi';
                    }
                    if (value.trim().length > 150) {
                      return 'Maksimal 150 karakter';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Deskripsi wajib diisi'
                      : null,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _price,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Harga per satuan',
                          prefixText: 'Rp ',
                        ),
                        validator: (value) {
                          final number = num.tryParse(
                            value?.replaceAll(',', '.') ?? '',
                          );
                          if (number == null || number <= 0) {
                            return 'Harga harus > 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _stock,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Stok'),
                        validator: (value) {
                          final number = int.tryParse(value ?? '');
                          if (number == null || number < 0) {
                            return 'Stok tidak valid';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _weight,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Berat per satuan (gram)',
                    helperText: 'Dipakai untuk menghitung ongkir ekspedisi',
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String?>(
                  initialValue: _quality,
                  decoration: const InputDecoration(
                    labelText: 'Kualitas (opsional)',
                  ),
                  items: const [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Tidak ditentukan'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'Premium',
                      child: Text('Premium'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'Grade A',
                      child: Text('Grade A'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'Grade B',
                      child: Text('Grade B'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'Standar',
                      child: Text('Standar'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'Organik',
                      child: Text('Organik'),
                    ),
                  ],
                  onChanged: (value) => setState(() => _quality = value),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _minPrice,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Harga min. nego',
                          prefixText: 'Rp ',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _maxPrice,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Harga maks. nego',
                          prefixText: 'Rp ',
                        ),
                        validator: (value) {
                          final max = num.tryParse(
                            value?.replaceAll(',', '.') ?? '',
                          );
                          final min = num.tryParse(
                            _minPrice.text.replaceAll(',', '.'),
                          );
                          if (max != null && min != null && max < min) {
                            return 'Maks. harus >= min.';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _fixedPrice,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Harga tetap (opsional)',
                          prefixText: 'Rp ',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _minWeight,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Min. berat nego',
                          suffixText: 'gram',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _location,
                  decoration: const InputDecoration(
                    labelText: 'Lokasi komoditas (opsional)',
                    helperText: 'Kosongkan untuk memakai lokasi toko',
                  ),
                ),
                const SizedBox(height: 14),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _isPublished,
                  onChanged: (value) => setState(() => _isPublished = value),
                  title: const Text(
                    'Tampilkan di marketplace',
                    style: TextStyle(fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Jika dimatikan, komoditas hanya terlihat oleh Anda.',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _unit,
                  decoration: const InputDecoration(labelText: 'Satuan'),
                  items: _units
                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (value) => setState(() => _unit = value ?? 'kg'),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'ready', child: Text('Tersedia')),
                    DropdownMenuItem(
                      value: 'sold_out',
                      child: Text('Stok habis'),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _status = value ?? 'ready'),
                ),
                if (_photo.text.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      'Foto wajib diunggah sebelum menyimpan.',
                      style: TextStyle(
                        color: _photo.text.isEmpty
                            ? const Color(0xFFC0392B)
                            : AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
  );
}
