import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../shared/orders/order_detail_screen.dart';

/// Halaman checkout ringkas: hanya item terpilih dari keranjang.
/// Tidak ada pembayaran online maupun data alamat wajib.
class CheckoutScreen extends StatefulWidget {
  final List<dynamic> selectedItems;

  const CheckoutScreen({super.key, required this.selectedItems});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _saving = false;

  List<Map<String, dynamic>> get _items => widget.selectedItems
      .map((raw) => Map<String, dynamic>.from(raw as Map))
      .toList();

  List<int> get _itemIds => _items
      .map((item) => int.tryParse('${item['id']}') ?? 0)
      .where((id) => id > 0)
      .toList();

  num get _subtotal => _items.fold<num>(
    0,
    (sum, item) =>
        sum +
        (num.tryParse('${item['harga_efektif'] ?? item['harga'] ?? 0}') ?? 0) *
            (num.tryParse('${item['jumlah']}') ?? 0),
  );

  // Fee layanan KompasDesa 0.5% (sama dengan backend). Backend tetap otoritatif.
  num get _serviceFee => (_subtotal * 0.005).round();
  num get _total => _subtotal + _serviceFee;

  Future<void> _submit() async {
    if (_saving) return;
    if (_items.isEmpty || _itemIds.length != _items.length) {
      showMessage(context, 'Pilih minimal satu produk untuk dipesan.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      // Pesanan dibuat di backend (tersimpan + stok dikurangi). Tidak ada
      // pembayaran online; default pengiriman diambil sendiri.
      final orders = await Api.checkout(itemIds: _itemIds);
      if (!mounted) return;
      if (orders.isEmpty) {
        showMessage(context, 'Pesanan gagal dibuat. Coba lagi.', error: true);
        return;
      }
      final numbers = orders
          .map((o) => '#${o['id']}')
          .where((s) => s != '#null')
          .join(', ');
      final firstId = int.tryParse('${orders.first['id']}');
      final goToOrders = await _showSuccess(numbers);
      if (!mounted) return;
      if (goToOrders && firstId != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(id: firstId)),
        );
      } else {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _showSuccess(String numbers) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppTheme.cardRadius),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 32,
              backgroundColor: Color(0xFFE6F4EC),
              child: Icon(Icons.check_circle, color: AppTheme.primary, size: 44),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pesanan Berhasil!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Pesanan kamu berhasil dibuat dan telah masuk ke daftar pesanan. '
              'Silakan pantau perkembangan pesanan melalui halaman Pemesanan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            if (numbers.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Nomor pesanan: $numbers',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali ke Beranda'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lihat Pesanan'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(title: 'Produk dipesan (${items.length})'),
          const SizedBox(height: 6),
          ...items.map(_productCard),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _row('Subtotal', rupiah(_subtotal)),
                  const SizedBox(height: 6),
                  _row('Biaya layanan', rupiah(_serviceFee)),
                  const Divider(height: 20),
                  _row('Total pesanan', rupiah(_total), bold: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pesanan akan langsung diproses oleh petani. '
            'Status pesanan dapat dipantau di halaman Pemesanan.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _submit,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(_saving ? 'Memproses...' : 'Buat Pesanan'),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _productCard(Map<String, dynamic> item) {
    final price = num.tryParse('${item['harga_efektif'] ?? item['harga'] ?? 0}') ?? 0;
    final qty = num.tryParse('${item['jumlah']}') ?? 0;
    final foto = item['foto_produk']?.toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: AppTheme.radius,
              child: foto != null && foto.isNotEmpty
                  ? Image.network(
                      foto,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholder(),
                    )
                  : _placeholder(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item['nama_produk'] ?? 'Produk'}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (item['farmer_nama'] != null)
                    Text(
                      'Toko ${item['farmer_nama']}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '${rupiah(price)} × ${angka(qty)} ${item['satuan'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              rupiah(price * qty),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
    width: 56,
    height: 56,
    color: AppTheme.softBackground,
    child: const Icon(Icons.image_outlined, color: AppTheme.textSecondary),
  );

  Widget _row(String label, String value, {bool bold = false}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 12),
      Text(
        value,
        style: TextStyle(
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: bold ? AppTheme.primary : null,
        ),
      ),
    ],
  );
}
