import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';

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
      final url = result is Map ? (result['redirect_url'] ?? '') : '';
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Lanjutkan pembayaran'),
          content: Text(
            url.toString().isNotEmpty
                ? 'Buka tautan pembayaran berikut:\n\n$url'
                : 'Token pembayaran berhasil dibuat. Selesaikan pembayaran melalui halaman pesanan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    }
  }

  Future<void> _review() async {
    final rating = await showDialog<int>(
      context: context,
      builder: (context) => const _ReviewDialog(),
    );
    if (rating == null) return;
    final ok = await runAction(
      context,
      () => Api.createReview(orderId: widget.id, rating: rating),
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
                    ListTile(
                      title: const Text(
                        'Total',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      trailing: Text(
                        rupiah(order['total_harga']),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                          fontSize: 16,
                        ),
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
                  title: const Text('Alamat / metode penerimaan'),
                  subtitle: Text('${order['alamat_pengiriman'] ?? '-'}'),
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
                label: const Text('Bayar sekarang'),
              ),
            );
            buttons.add(const SizedBox(height: 8));
            buttons.add(
              OutlinedButton.icon(
                onPressed: _cancel,
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Batalkan pesanan'),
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

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Beri ulasan'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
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
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _rating),
        child: const Text('Kirim'),
      ),
    ],
  );
}
