import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';

class HarvestDetailScreen extends StatelessWidget {
  final Map<String, dynamic> schedule;

  const HarvestDetailScreen({super.key, required this.schedule});

  Future<void> _setStatus(BuildContext context, String status) async {
    final id = int.tryParse('${schedule['id']}');
    if (id == null) return;
    final ok = await runAction(
      context,
      () => Api.updateHarvest(id, {'status': status}),
      success: 'Jadwal diperbarui',
    );
    if (ok && context.mounted) Navigator.pop(context, true);
  }

  Future<void> _delete(BuildContext context) async {
    final id = int.tryParse('${schedule['id']}');
    if (id == null) return;
    final confirmed = await confirm(
      context,
      title: 'Hapus jadwal panen?',
      message: 'Jadwal ini akan dihapus dari kalender.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!confirmed) return;
    final ok = await runAction(
      context,
      () => Api.deleteHarvest(id),
      success: 'Jadwal dihapus',
    );
    if (ok && context.mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final photo = schedule['foto_produk']?.toString();
    return Scaffold(
      appBar: AppBar(title: const Text('Detail jadwal panen')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context, false),
                  icon: const Icon(Icons.close),
                  label: const Text('Tutup'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _setStatus(context, 'harvested'),
                  icon: const Icon(Icons.check),
                  label: const Text('Tandai dipanen'),
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: AppTheme.cardRadius,
            child: photo != null
                ? Image.network(
                    photo,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const _Placeholder(),
                  )
                : const _Placeholder(),
          ),
          const SizedBox(height: 16),
          Text(
            '${schedule['nama_produk'] ?? 'Produk'}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          StatusChip(status: '${schedule['status']}'),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.calendar_today_outlined,
                    color: AppTheme.primary,
                  ),
                  title: const Text('Tanggal panen'),
                  subtitle: Text(tanggal(schedule['tanggal'])),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.scale_outlined,
                    color: AppTheme.primary,
                  ),
                  title: const Text('Estimasi hasil'),
                  subtitle: Text(
                    '${angka(schedule['estimasi_jumlah'])} ${schedule['satuan'] ?? ''}',
                  ),
                ),
                if (schedule['catatan'] != null)
                  ListTile(
                    leading: const Icon(
                      Icons.notes_outlined,
                      color: AppTheme.primary,
                    ),
                    title: const Text('Catatan'),
                    subtitle: Text('${schedule['catatan']}'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => HarvestFormScreen(
                    schedule: schedule,
                    products: [
                      {
                        'id': schedule['product_id'],
                        'nama_produk': schedule['nama_produk'],
                      },
                    ],
                  ),
                ),
              );
              if (changed == true && context.mounted)
                Navigator.pop(context, true);
            },
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Ubah jadwal'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline, color: Color(0xFFC0392B)),
            label: const Text(
              'Hapus jadwal',
              style: TextStyle(color: Color(0xFFC0392B)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => Container(
    height: 190,
    color: AppTheme.softBackground,
    child: const Center(
      child: Icon(
        Icons.agriculture_outlined,
        size: 54,
        color: AppTheme.textSecondary,
      ),
    ),
  );
}

class HarvestFormScreen extends StatefulWidget {
  final Map<String, dynamic>? schedule;
  final List<dynamic> products;

  const HarvestFormScreen({super.key, this.schedule, required this.products});

  @override
  State<HarvestFormScreen> createState() => _HarvestFormScreenState();
}

class _HarvestFormScreenState extends State<HarvestFormScreen> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _note = TextEditingController();
  int? _productId;
  DateTime _date = DateTime.now();
  String _status = 'planned';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.schedule;
    _productId = int.tryParse('${s?['product_id'] ?? ''}');
    _quantity.text = '${s?['estimasi_jumlah'] ?? ''}';
    _note.text = '${s?['catatan'] ?? ''}';
    _status = s?['status']?.toString() ?? 'planned';
    final parsed = parseTanggal(s?['tanggal']);
    if (parsed != null) _date = parsed;
    if (_productId == null && widget.products.isNotEmpty) {
      _productId = int.tryParse('${widget.products.first['id']}');
    }
  }

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 5),
      builder: (context, child) => Theme(
        data: Theme.of(context)
            .copyWith(colorScheme: Theme.of(context).colorScheme),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (widget.products.isEmpty) {
      showMessage(context, 'Tambahkan produk terlebih dahulu', error: true);
      return;
    }
    setState(() => _saving = true);
    final data = {
      'product_id': _productId,
      'tanggal':
          '${_date.year.toString().padLeft(4, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
      'estimasi_jumlah': num.tryParse(_quantity.text.replaceAll(',', '.')),
      'status': _status,
      'catatan': _note.text.trim().isEmpty ? null : _note.text.trim(),
    };
    final id = int.tryParse('${widget.schedule?['id']}');
    try {
      if (id != null) {
        await Api.updateHarvest(id, data);
      } else {
        await Api.createHarvest(data);
      }
      if (!mounted) return;
      showMessage(
        context,
        id == null ? 'Jadwal panen dibuat' : 'Jadwal diperbarui',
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
      title: Text(
        widget.schedule == null ? 'Tambah jadwal panen' : 'Edit jadwal panen',
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Simpan jadwal'),
        ),
      ),
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<int>(
            initialValue: _productId,
            decoration: const InputDecoration(labelText: 'Produk'),
            items: widget.products.map((p) {
              final id = int.tryParse('${p['id']}') ?? 0;
              return DropdownMenuItem<int>(
                value: id,
                child: Text('${p['nama_produk'] ?? 'Produk'}'),
              );
            }).toList(),
            validator: (value) => value == null ? 'Pilih produk' : null,
            onChanged: (value) => setState(() => _productId = value),
          ),
          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined, color: AppTheme.primary),
            title: const Text('Tanggal panen'),
            subtitle: Text(tanggal(_date)),
            trailing: const Icon(Icons.edit_outlined, size: 18),
            onTap: _pickDate,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _quantity,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Estimasi jumlah panen',
              suffixText: 'sesuai satuan produk',
            ),
            validator: (value) {
              final n = num.tryParse(value?.replaceAll(',', '.') ?? '');
              if (n == null || n <= 0) return 'Jumlah harus lebih dari 0';
              return null;
            },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Status'),
            items: const [
              DropdownMenuItem(value: 'planned', child: Text('Direncanakan')),
              DropdownMenuItem(value: 'harvested', child: Text('Dipanen')),
              DropdownMenuItem(value: 'cancelled', child: Text('Dibatalkan')),
            ],
            onChanged: (value) => setState(() => _status = value ?? 'planned'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _note,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
          ),
        ],
      ),
    ),
  );
}
