import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_helpers.dart';
import '../../core/app_theme.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> product;
  const ProductDetailScreen({super.key, required this.product});
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final quantity = TextEditingController(text: '1');
  final price = TextEditingController();
  final message = TextEditingController();

  @override
  void initState() { super.initState(); price.text = '${widget.product['harga'] ?? ''}'; }

  @override
  void dispose() { quantity.dispose(); price.dispose(); message.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final id = int.tryParse('${p['id']}') ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail komoditas')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        ClipRRect(borderRadius: BorderRadius.circular(18), child: AspectRatio(aspectRatio: 1.25,
          child: p['foto_produk'] != null ? Image.network(p['foto_produk'], fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(Icons.agriculture, size: 80))
            : const Icon(Icons.agriculture, size: 80))),
        const SizedBox(height: 18),
        Text('${p['nama_produk']}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Text(rupiah(p['harga']), style: const TextStyle(fontSize: 20, color: AppTheme.green, fontWeight: FontWeight.bold)),
        Text('Stok: ${p['stok']} ${p['satuan'] ?? ''}'),
        const SizedBox(height: 12),
        Text('${p['deskripsi'] ?? 'Belum ada deskripsi.'}'),
        const SizedBox(height: 24),
        TextField(controller: quantity, keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Jumlah (${p['satuan'] ?? 'unit'})')),
        const SizedBox(height: 12),
        ElevatedButton.icon(onPressed: () => runAction(context,
          () => Api.addToCart(id, num.tryParse(quantity.text) ?? 1)),
          icon: const Icon(Icons.shopping_cart_outlined), label: const Text('Tambah ke keranjang')),
        const Divider(height: 36),
        const Text('Ajukan negosiasi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        TextField(controller: price, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Harga penawaran per satuan')),
        const SizedBox(height: 12),
        TextField(controller: message, decoration: const InputDecoration(labelText: 'Pesan (opsional)')),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => runAction(context, () => Api.createNegotiation(
          productId: id, price: num.tryParse(price.text) ?? 0,
          quantity: num.tryParse(quantity.text) ?? 1, message: message.text)),
          child: const Text('Kirim penawaran')),
      ]),
    );
  }
}
