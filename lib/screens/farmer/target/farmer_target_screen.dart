import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/farmer/farmer_ui.dart';

class FarmerTargetScreen extends StatefulWidget {
  const FarmerTargetScreen({super.key});

  @override
  State<FarmerTargetScreen> createState() => _FarmerTargetScreenState();
}

class _FarmerTargetScreenState extends State<FarmerTargetScreen> {
  late Future<Map<String, dynamic>?> _future = Api.farmerSalesTarget();
  final _amount = TextEditingController();
  String _periode = 'monthly';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadForm();
  }

  Future<void> _loadForm() async {
    final target = await _future;
    if (!mounted || target == null) return;
    setState(() {
      _amount.text = '${num.tryParse('${target['target_amount']}')?.toInt() ?? ''}';
      _periode = '${target['periode'] ?? 'monthly'}';
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() => _future = Api.farmerSalesTarget());
    _loadForm();
  }

  Future<void> _save() async {
    final amount = num.tryParse(
      _amount.text.replaceAll('.', '').replaceAll(',', '.'),
    );
    if (amount == null || amount <= 0) {
      showMessage(context, 'Target harus lebih dari 0', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await Api.saveSalesTarget(amount: amount, periode: _periode);
      if (!mounted) return;
      showMessage(context, 'Target penjualan disimpan');
      _reload();
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static const _periodes = [
    ('monthly', 'Bulanan', 'Target dihitung untuk bulan berjalan'),
    ('quarterly', 'Triwulan', 'Target dihitung untuk kuartal berjalan'),
    ('yearly', 'Tahunan', 'Target dihitung untuk tahun berjalan'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Target Penjualan'),
    ),
    body: FutureBuilder<Map<String, dynamic>?>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(error: snapshot.error!, onRetry: _reload);
        }
        final target = snapshot.data;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            if (target != null) _summary(target),
            if (target != null) const SizedBox(height: 14),
            FarmerSectionCard(
              title: target == null ? 'Tetapkan target' : 'Perbarui target',
              subtitle: 'Target pendapatan dari pesanan berstatus selesai.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nominal target',
                      prefixText: 'Rp ',
                      helperText: 'Contoh: 5000000',
                    ),
                  ),
                  const SizedBox(height: 14),
                  ..._periodes.map((item) {
                    final selected = _periode == item.$1;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: AppTheme.radius,
                        onTap: () => setState(() => _periode = item.$1),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.primarySoft
                                : Colors.white,
                            borderRadius: AppTheme.radius,
                            border: Border.all(
                              color: selected
                                  ? AppTheme.primary
                                  : AppTheme.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                selected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                size: 18,
                                color: selected
                                    ? AppTheme.primary
                                    : AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.$2,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      item.$3,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan target'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FarmerSectionCard(
              title: 'Cara perhitungan',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Pencapaian dihitung otomatis dari jumlah total pesanan berstatus selesai pada periode yang dipilih.',
                    style: TextStyle(fontSize: 12, height: 1.5),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Perbarui target kapan saja; riwayat pencapaian tetap mengikuti pesanan yang ada.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _summary(Map<String, dynamic> target) {
    final percent = num.tryParse('${target['progress']}') ?? 0;
    final achieved = num.tryParse('${target['achieved']}') ?? 0;
    final amount = num.tryParse('${target['target_amount']}') ?? 0;
    final remaining = num.tryParse('${target['remaining']}') ?? 0;
    final periode = _periodes.firstWhere(
      (e) => e.$1 == '${target['periode']}',
      orElse: () => _periodes.first,
    ).$2;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppTheme.cardRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flag_outlined, color: AppTheme.gold),
              const SizedBox(width: 8),
              Text(
                'Target $periode',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${percent.toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0, 1),
              minHeight: 9,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.gold),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            rupiah(achieved),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'dari ${rupiah(amount)}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _mini('Sisa target', compactRupiah(remaining)),
              _mini('Mulai', tanggal(target['start_date'])),
              _mini('Berakhir', tanggal(target['end_date'])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mini(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 9),
        ),
      ],
    ),
  );
}
