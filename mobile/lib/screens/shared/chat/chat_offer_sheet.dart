import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../services/api.dart';

class ChatOfferSheet extends StatefulWidget {
  final int farmerId;
  final Map<String, dynamic>? initialProduct;

  const ChatOfferSheet({
    super.key,
    required this.farmerId,
    this.initialProduct,
  });

  @override
  State<ChatOfferSheet> createState() => _ChatOfferSheetState();
}

class _ChatOfferSheetState extends State<ChatOfferSheet> {
  late Future<List<dynamic>> _products = Api.farmerProducts(widget.farmerId);
  Map<String, dynamic>? _product;
  final _price = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _note = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialProduct != null) {
      _product = widget.initialProduct;
      _price.text = '${_product?['harga'] ?? ''}';
    }
  }

  @override
  void dispose() {
    _price.dispose();
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final product = _product;
    if (product == null) {
      showMessage(context, 'Pilih produk terlebih dahulu', error: true);
      return;
    }
    final price = num.tryParse(_price.text.replaceAll(RegExp(r'[^0-9.]'), ''));
    final qty = num.tryParse(_qty.text);
    final productId = int.tryParse('${product['id']}');
    if (productId == null ||
        price == null ||
        price <= 0 ||
        qty == null ||
        qty < 1) {
      showMessage(context, 'Harga dan jumlah wajib diisi', error: true);
      return;
    }
    setState(() => _sending = true);
    try {
      await Api.createNegotiation(
        productId: productId,
        price: price,
        quantity: qty,
        message: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      left: 16,
      right: 16,
      top: 16,
      bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Kirim penawaran',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<dynamic>>(
            future: _products,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return ErrorView(
                  error: snapshot.error!,
                  onRetry: () => setState(
                    () => _products = Api.farmerProducts(widget.farmerId),
                  ),
                );
              }
              final products = List<dynamic>.from(snapshot.data ?? []);
              if (products.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Petani ini belum punya produk.'),
                );
              }
              _product ??= Map<String, dynamic>.from(products.first);
              _price.text.isEmpty
                  ? _price.text = '${_product?['harga'] ?? ''}'
                  : null;
              return DropdownButtonFormField<Map<String, dynamic>>(
                initialValue: _product,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Produk'),
                items: products.map((raw) {
                  final product = Map<String, dynamic>.from(raw);
                  return DropdownMenuItem<Map<String, dynamic>>(
                    value: product,
                    child: Text(
                      '${product['nama_produk']} • ${rupiah(product['harga'])}/${product['satuan'] ?? ''}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _product = value;
                    _price.text = '${value?['harga'] ?? ''}';
                  });
                },
              );
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Harga penawaran per satuan',
              prefixText: 'Rp ',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _qty,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Jumlah'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _sending ? null : _submit,
            icon: const Icon(Icons.send_outlined),
            label: Text(_sending ? 'Mengirim...' : 'Kirim penawaran'),
          ),
        ],
      ),
    ),
  );
}
