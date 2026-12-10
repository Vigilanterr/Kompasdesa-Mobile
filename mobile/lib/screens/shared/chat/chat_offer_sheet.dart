import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../negotiation/negotiation_product_picker.dart';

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

  Future<void> _pickProduct() async {
    final selected = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => NegotiationProductPicker(farmerId: widget.farmerId),
      ),
    );
    if (selected == null) return;
    setState(() {
      _product = selected;
      _price.text = '${selected['harga'] ?? ''}';
    });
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
          InkWell(
            onTap: _pickProduct,
            borderRadius: AppTheme.radius,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: AppTheme.radius,
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.inventory_2_outlined, color: AppTheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Produk',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          _product?['nama_produk']?.toString() ??
                              'Pilih produk petani',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_product != null)
                          Text(
                            '${rupiah(_product?['harga'])} / ${_product?['satuan'] ?? 'unit'}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
                ],
              ),
            ),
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
