import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../user/payment/payment_screen.dart';

class _ReviewInput {
  final int rating;
  final String comment;
  final List<String> photos;

  const _ReviewInput({
    required this.rating,
    required this.comment,
    required this.photos,
  });
}

class OrderDetailScreen extends StatefulWidget {
  final int id;

  const OrderDetailScreen({super.key, required this.id});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<Map<String, dynamic>> _future = Api.order(widget.id);
  String? _role;

  @override
  void initState() {
    super.initState();
    Api.role.then((value) {
      if (mounted) setState(() => _role = value);
    });
  }

  Future<void> _reload() async {
    setState(() => _future = Api.order(widget.id));
  }

  Future<void> _changeStatus(String status) async {
    final ok = await runAction(
      context,
      () => Api.updateOrderStatus(widget.id, status),
      success: 'Status diperbarui',
    );
    if (ok) _reload();
  }

  Future<void> _cancel() async {
    final confirmed = await confirm(
      context,
      title: 'Batalkan pesanan?',
      message: 'Stok produk akan dikembalikan.',
      confirmLabel: 'Batalkan',
      danger: true,
    );
    if (!confirmed) return;
    final ok = await runAction(
      context,
      () => Api.cancelOrder(widget.id),
      success: 'Pesanan dibatalkan',
    );
    if (ok) _reload();
  }

  Future<void> _pay() async {
    try {
      final result = await Api.createPayment(widget.id);
      if (!mounted) return;
      final map = result is Map ? Map<String, dynamic>.from(result) : <String, dynamic>{};
      final payment = map['payment'] is Map ? Map<String, dynamic>.from(map['payment']) : <String, dynamic>{};
      final status = payment['status']?.toString();
      if (status == 'paid') {
        showMessage(context, AppLocalizations.of(context).payment_success);
        _reload();
        return;
      }
      final url = (map['redirect_url'] ?? '').toString();
      final token = (map['snap_token'] ?? '').toString();
      if (url.isEmpty && token.isEmpty) {
        showMessage(context, AppLocalizations.of(context).payment_pending);
        _reload();
        return;
      }
      final orderData = await _future;
      final total = num.tryParse('${orderData['total_harga'] ?? payment['jumlah_pembayaran'] ?? 0}') ?? 0;
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            orderId: widget.id,
            redirectUrl: url,
            snapToken: token.isEmpty ? null : token,
            total: total,
            orderLabel: '#${widget.id}',
          ),
        ),
      );
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    }
  }

  Future<void> _review() async {
    final input = await showDialog<_ReviewInput>(
      context: context,
      builder: (context) => const _ReviewDialog(),
    );
    if (input == null) return;
    final ok = await runAction(
      context,
      () => Api.createReview(
        orderId: widget.id,
        rating: input.rating,
        comment: input.comment,
        photoUrls: input.photos,
      ),
      success: 'Terima kasih atas ulasan Anda',
    );
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Pesanan #${widget.id}')),
    bottomNavigationBar: _actions(),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(error: snapshot.error!, onRetry: _reload);
        }
        final order = snapshot.data!;
        final items = List<dynamic>.from(order['items'] ?? []);
        final status = order['status']?.toString();
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Pesanan #${order['id']}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          StatusChip(status: status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tanggalWaktu(
                          order['created_at'] ?? order['tanggal_pesanan'],
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      if (order['farmer_nama'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Petani: ${order['farmer_nama']}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      if (order['buyer_nama'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Pembeli: ${order['buyer_nama']}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    const ListTile(
                      leading: Icon(
                        Icons.shopping_bag_outlined,
                        color: AppTheme.primary,
                      ),
                      title: Text('Produk dipesan'),
                    ),
                    ...items.map((raw) {
                      final item = Map<String, dynamic>.from(raw);
                      return ListTile(
                        title: Text('${item['nama_produk'] ?? 'Produk'}'),
                        subtitle: Text(
                          '${angka(item['jumlah'])} × ${rupiah(item['harga_satuan'])}',
                        ),
                        trailing: Text(
                          rupiah(item['subtotal']),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      );
                    }),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Column(
                        children: [
                          if (order['subtotal_produk'] != null)
                            _amountRow(AppLocalizations.of(context).checkout_subtotal, rupiah(order['subtotal_produk'])),
                          if (order['service_fee_amount'] != null)
                            _amountRow(AppLocalizations.of(context).checkout_serviceFee, rupiah(order['service_fee_amount'])),
                          if (order['shipping_cost'] != null)
                            _amountRow(AppLocalizations.of(context).checkout_shippingCost, rupiah(order['shipping_cost'])),
                          const SizedBox(height: 4),
                          _amountRow(
                            AppLocalizations.of(context).checkout_totalPayment,
                            rupiah(order['total_harga']),
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.location_on_outlined,
                    color: AppTheme.primary,
                  ),
                  title: Text(AppLocalizations.of(context).order_address),
                  subtitle: Text(
                    [
                      order['shipping_method'] == 'expedition'
                          ? AppLocalizations.of(context).shipping_expedition
                          : AppLocalizations.of(context).shipping_selfPickup,
                      if (order['shipping_courier'] != null)
                        '${order['shipping_courier']} ${order['shipping_service'] ?? ''}',
                      '${order['alamat_pengiriman'] ?? '-'}',
                    ].join(' • '),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _timeline(status),
            ],
          ),
        );
      },
    ),
  );

  Widget _actions() {
    if (_role == null) return const SizedBox.shrink();
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final status = snapshot.data!['status']?.toString();
        final buttons = <Widget>[];
        if (_role == 'petani') {
          final next = switch (status) {
            'pending' => 'confirmed',
            'confirmed' => 'processing',
            'processing' => 'shipped',
            'shipped' => 'completed',
            _ => null,
          };
          if (next != null) {
            buttons.add(
              FilledButton.icon(
                onPressed: () => _changeStatus(next),
                icon: const Icon(Icons.check_circle_outline),
                label: Text(_nextLabel(next)),
              ),
            );
          }
        } else {
          if (status == 'pending') {
            buttons.add(
              FilledButton.icon(
                onPressed: _pay,
                icon: const Icon(Icons.payment_outlined),
                label: Text(AppLocalizations.of(context).order_payNow),
              ),
            );
            buttons.add(const SizedBox(height: 8));
            buttons.add(
              OutlinedButton.icon(
                onPressed: _cancel,
                icon: const Icon(Icons.cancel_outlined),
                label: Text(AppLocalizations.of(context).order_cancel),
              ),
            );
          }
          if (status == 'completed') {
            buttons.add(
              FilledButton.icon(
                onPressed: _review,
                icon: const Icon(Icons.star_border),
                label: const Text('Beri ulasan'),
              ),
            );
          }
        }
        if (buttons.isEmpty) return const SizedBox.shrink();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: buttons),
          ),
        );
      },
    );
  }

  String _nextLabel(String status) => switch (status) {
    'confirmed' => 'Konfirmasi pesanan',
    'processing' => 'Mulai proses',
    'shipped' => 'Tandai dikirim',
    'completed' => 'Tandai selesai',
    _ => 'Ubah status',
  };

  Widget _amountRow(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(child: Text(label, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w700 : FontWeight.w400))),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: bold ? AppTheme.primary : null,
          ),
        ),
      ],
    ),
  );

  Widget _timeline(String? status) {
    const steps = [
      'pending',
      'confirmed',
      'processing',
      'shipped',
      'completed',
    ];
    final current = steps.indexOf(status ?? '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Perkembangan pesanan',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        ...steps.asMap().entries.map((entry) {
          final done = entry.key <= current && current >= 0;
          final color = done ? AppTheme.primary : AppTheme.border;
          return Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(
                  done ? Icons.check : Icons.circle,
                  size: done ? 14 : 8,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                statusLabel(steps[entry.key]),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: done ? FontWeight.w700 : FontWeight.normal,
                  color: done ? AppTheme.textPrimary : AppTheme.textSecondary,
                ),
              ),
            ],
          );
        }),
        if (status == 'cancelled') ...[
          const SizedBox(height: 8),
          const Text(
            'Pesanan dibatalkan',
            style: TextStyle(color: Color(0xFFC0392B)),
          ),
        ],
      ],
    );
  }
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog();

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  int _rating = 5;
  final _comment = TextEditingController();
  final List<String> _photos = <String>[];
  bool _uploading = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final base64 = await pickImageBase64(context);
    if (base64 == null) return;
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final url = await Api.uploadGenericPhoto(base64, folder: 'reviews');
      if (!mounted) return;
      setState(() => _photos.add(url));
    } catch (e) {
      if (mounted) setState(() => _error = pesanError(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Beri ulasan'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              return IconButton(
                onPressed: () => setState(() => _rating = index + 1),
                icon: Icon(
                  index < _rating ? Icons.star : Icons.star_border,
                  color: AppTheme.gold,
                  size: 30,
                ),
              );
            }),
          ),
          TextField(
            controller: _comment,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Komentar (opsional)'),
          ),
          const SizedBox(height: 12),
          if (_photos.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final url in _photos)
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: AppTheme.radius,
                        child: Image.network(
                          url,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 72,
                            height: 72,
                            color: AppTheme.softBackground,
                            child: const Icon(
                              Icons.image_not_supported_outlined,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: InkWell(
                          onTap: () => setState(() => _photos.remove(url)),
                          child: const CircleAvatar(
                            radius: 11,
                            backgroundColor: Colors.black54,
                            child: Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          if (_photos.isNotEmpty) const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _uploading ? null : _addPhoto,
            icon: _uploading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_photo_alternate_outlined),
            label: Text(_uploading ? 'Mengunggah...' : 'Tambah foto (maks. 5)'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: _photos.length > 5
            ? null
            : () => Navigator.pop(
                context,
                _ReviewInput(
                  rating: _rating,
                  comment: _comment.text.trim(),
                  photos: List<String>.from(_photos),
                ),
              ),
        child: const Text('Kirim'),
      ),
    ],
  );
}
