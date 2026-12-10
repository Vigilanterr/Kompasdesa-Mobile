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
  final List<String> _photos = [];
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
    final mainPhoto = product?['foto_produk']?.toString() ?? '';
    if (mainPhoto.isNotEmpty) _photos.add(mainPhoto);
    final extraPhotos = product?['foto_tambahan'];
    if (extraPhotos is List) {
      _photos.addAll(
        extraPhotos.map((e) => e.toString()).where((e) => e.isNotEmpty),
      );
    }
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
      final list = (await Api.categories())
          .where((c) => '${c['nama_kategori']}'.toLowerCase() != 'semua')
          .toList();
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
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= 3) return;
    final base64 = await pickImageBase64(context);
    if (base64 == null) return;
    setState(() => _saving = true);
    try {
      final url = await Api.uploadProductPhoto(base64);
      if (!mounted) return;
      setState(() => _photos.add(url));
      showMessage(context, 'Foto berhasil diunggah');
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final id = widget.id;
    if (id == null) return;
    final confirmed = await confirm(
      context,
      title: 'Hapus produk?',
      message: '"${_name.text.trim()}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!confirmed) return;
    setState(() => _saving = true);
    try {
      await Api.deleteProduct(id);
      if (!mounted) return;
      showMessage(context, 'Produk dihapus');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_photos.isEmpty) {
      showMessage(context, 'Minimal 1 foto produk wajib diunggah', error: true);
      return;
    }
    setState(() => _saving = true);
    final data = <String, dynamic>{
      'nama_produk': _name.text.trim(),
      'deskripsi': _description.text.trim(),
      'harga': num.tryParse(_price.text.replaceAll(',', '.')) ?? 0,
      'stok': int.tryParse(_stock.text) ?? 0,
      'satuan': _unit,
      'foto_produk': _photos.first,
      'foto_tambahan': _photos.skip(1).toList(),
      'status': _status,
      'category_id': _categoryId,
      'is_published': _isPublished,
      if (_quality != null && _quality!.isNotEmpty) 'quality': _quality,
      'lokasi': _location.text.trim(),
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

  Future<void> _removePhoto(int index) async {
    setState(() => _photos.removeAt(index));
  }

  Widget _photoTile(int index) => Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: AppTheme.radius,
            child: Image.network(
              _photos[index],
              width: 92,
              height: 92,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _photoPlaceholder(),
            ),
          ),
          if (index == 0)
            Positioned(
              bottom: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Utama',
                  style: TextStyle(color: Colors.white, fontSize: 8),
                ),
              ),
            ),
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: _saving ? null : () => _removePhoto(index),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      );

  Widget _addPhotoTile() => GestureDetector(
        onTap: _saving ? null : _pickPhoto,
        child: Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: AppTheme.softBackground,
            borderRadius: AppTheme.radius,
            border: Border.all(
              color: AppTheme.border,
              style: BorderStyle.solid,
              width: 1,
            ),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_a_photo_outlined, size: 26, color: AppTheme.primary),
              SizedBox(height: 6),
              Text('Tambah', style: TextStyle(fontSize: 11, color: AppTheme.primary)),
            ],
          ),
        ),
      );

  Widget _photoPlaceholder() => Container(
        width: 92,
        height: 92,
        color: AppTheme.softBackground,
        child: const Icon(Icons.image_not_supported_outlined, color: AppTheme.textSecondary),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.id == null ? 'Tambah produk' : 'Edit produk'),
    ),
    body: _loading
        ? const LoadingView()
        : Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SizedBox(height: 16),
                Text(
                  'Foto produk (maks 3)',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ...List.generate(_photos.length, (i) => _photoTile(i)),
                    if (_photos.length < 3) _addPhotoTile(),
                  ],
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
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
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
                TextFormField(
                  controller: _location,
                  decoration: const InputDecoration(
                    labelText: 'Lokasi komoditas (opsional)',
                    helperText: 'Kosongkan untuk memakai lokasi toko',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan ke pembeli'),
                  subtitle: Text(
                    _isPublished
                        ? 'Produk tampil di beranda pembeli'
                        : 'Produk disembunyikan dari pembeli',
                  ),
                  value: _isPublished,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _isPublished = value),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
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
                        : const Text('Simpan produk'),
                  ),
                ),
                if (widget.id != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _saving || _loading ? null : _delete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus produk'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFC0392B),
                    ),
                  ),
                ],
              ],
            ),
          ),
  );
}