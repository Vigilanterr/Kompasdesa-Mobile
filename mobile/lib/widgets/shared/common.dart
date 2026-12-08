import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_theme.dart';
import '../../core/app_helpers.dart';
import '../../core/locale_controller.dart';
import '../../services/api.dart';

String statusLabel(String? status) {
  final en = LocaleController.instance.locale.value.languageCode == 'en';
  switch (status) {
    case 'pending':
      return en ? 'Awaiting confirmation' : 'Menunggu Konfirmasi';
    case 'confirmed':
      return en ? 'Confirmed' : 'Dikonfirmasi';
    case 'processing':
      return en ? 'Processing' : 'Diproses';
    case 'shipped':
      return en ? 'Shipped' : 'Dikirim';
    case 'completed':
      return en ? 'Completed' : 'Selesai';
    case 'cancelled':
      return en ? 'Cancelled' : 'Dibatalkan';
    case 'ready':
      return en ? 'Available' : 'Tersedia';
    case 'sold_out':
      return en ? 'Out of stock' : 'Stok habis';
    case 'accepted':
      return en ? 'Accepted' : 'Disetujui';
    case 'rejected':
      return en ? 'Rejected' : 'Ditolak';
    case 'superseded':
      return en ? 'Superseded' : 'Diganti';
    case 'paid':
      return en ? 'Paid' : 'Lunas';
    case 'failed':
      return en ? 'Failed' : 'Gagal';
    case 'refunded':
      return en ? 'Refunded' : 'Dikembalikan';
    case 'planned':
      return en ? 'Planned' : 'Direncanakan';
    case 'harvested':
      return en ? 'Harvested' : 'Dipanen';
    case 'expired':
      return en ? 'Expired' : 'Kedaluwarsa';
    default:
      return status ?? '-';
  }
}

Color statusColor(String? status) {
  switch (status) {
    case 'completed':
    case 'accepted':
    case 'paid':
    case 'ready':
    case 'harvested':
      return const Color(0xFF1B7F5A);
    case 'pending':
    case 'planned':
    case 'processing':
    case 'confirmed':
      return const Color(0xFF9A6B0B);
    case 'cancelled':
    case 'rejected':
    case 'failed':
    case 'sold_out':
      return const Color(0xFFC0392B);
    default:
      return AppTheme.textSecondary;
  }
}

class StatusChip extends StatelessWidget {
  final String? status;
  const StatusChip({super.key, this.status});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        statusLabel(status),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
      if (onAction != null)
        TextButton(
          onPressed: onAction,
          child: Text(actionLabel ?? 'Lihat semua'),
        ),
    ],
  );
}

class UserAvatar extends StatelessWidget {
  final String? imageUrl;
  final String? name;
  final double radius;

  const UserAvatar({super.key, this.imageUrl, this.name, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final initial = name?.trim().isEmpty ?? true
        ? '?'
        : name!.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
      backgroundImage: imageUrl != null && imageUrl!.isNotEmpty
          ? NetworkImage(imageUrl!)
          : null,
      onBackgroundImageError: imageUrl != null && imageUrl!.isNotEmpty
          ? (_, _) {}
          : null,
      child: imageUrl == null || imageUrl!.isEmpty
          ? Text(
              initial,
              style: const TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}

class ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback? onTap;

  const ProductCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context) {
    final photo = product['foto_produk']?.toString();
    final soldOut =
        product['status']?.toString() == 'sold_out' ||
        (num.tryParse(product['stok']?.toString() ?? '') ?? 0) <= 0;
    return InkWell(
      onTap: onTap,
      borderRadius: AppTheme.cardRadius,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: AppTheme.cardRadius,
          border: Border.all(color: AppTheme.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'product-${product['id']}',
                    child: photo != null && photo.isNotEmpty
                        ? Image.network(
                            photo,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const _PlaceholderPhoto(),
                          )
                        : const _PlaceholderPhoto(),
                  ),
                  if (soldOut)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusLabel('sold_out'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${product['nama_produk'] ?? 'Komoditas'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rupiah(product['harga']),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                  Text(
                    'per ${product['satuan'] ?? '-'}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if ('${product['farmer_nama'] ?? ''}'.isNotEmpty ||
                      '${product['lokasi'] ?? ''}'.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        [
                          product['farmer_nama'],
                          product['lokasi'],
                        ].where((v) => '${v ?? ''}'.isNotEmpty).join(' • '),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    'Stok ${angka(product['stok'])} ${product['satuan'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderPhoto extends StatelessWidget {
  const _PlaceholderPhoto();

  @override
  Widget build(BuildContext context) => Container(
    color: AppTheme.softBackground,
    child: const Center(
      child: Icon(
        Icons.agriculture_outlined,
        size: 40,
        color: AppTheme.textSecondary,
      ),
    ),
  );
}

Future<String?> pickImageBase64(BuildContext context) async {
  final picker = ImagePicker();
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Ambil foto'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Pilih dari galeri'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  final image = await picker.pickImage(
    source: source,
    maxWidth: 1400,
    maxHeight: 1400,
    imageQuality: 80,
  );
  if (image == null) return null;
  final bytes = await image.readAsBytes();
  final mime =
      image.mimeType ??
      (image.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg');
  return 'data:$mime;base64,${base64Encode(bytes)}';
}

/// Badge keranjang ringan tanpa state management tambahan.
class CartCount {
  static final ValueNotifier<int> value = ValueNotifier<int>(0);
  static bool _loading = false;

  static Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final cart = await Api.cart();
      final items = List<dynamic>.from(cart['items'] ?? []);
      value.value = items.fold<int>(
        0,
        (sum, item) => sum + (int.tryParse('${item['jumlah']}') ?? 0),
      );
    } catch (_) {
      // Biarkan angka terakhir tetap tampil saat offline.
    } finally {
      _loading = false;
    }
  }
}

class CartIconButton extends StatelessWidget {
  const CartIconButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: CartCount.value,
    builder: (context, count, _) => Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      child: IconButton(
        onPressed: onPressed,
        icon: const Icon(Icons.shopping_bag_outlined),
        tooltip: 'Keranjang',
      ),
    ),
  );
}
