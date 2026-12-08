import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';

class FarmerNotesScreen extends StatefulWidget {
  const FarmerNotesScreen({super.key});

  @override
  State<FarmerNotesScreen> createState() => _FarmerNotesScreenState();
}

class _FarmerNotesScreenState extends State<FarmerNotesScreen> {
  late Future<Map<String, dynamic>> _future = _load();
  String _tipe = 'all';
  List<dynamic> _products = [];

  Future<Map<String, dynamic>> _load() async {
    final user = await Api.savedUser;
    final farmerId = int.tryParse('${user?['id']}');
    final results = await Future.wait<dynamic>([
      Api.farmerNotes(tipe: _tipe == 'all' ? null : _tipe),
      farmerId == null ? Future.value(<dynamic>[]) : Api.farmerProducts(farmerId),
    ]);
    _products = List<dynamic>.from(results[1]);
    return {'notes': List<dynamic>.from(results[0])};
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _openForm([Map<String, dynamic>? note]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _NoteFormScreen(note: note, products: _products),
      ),
    );
    if (changed == true) _reload();
  }

  Future<void> _delete(Map<String, dynamic> note) async {
    final id = int.tryParse('${note['id']}');
    if (id == null) return;
    final confirmed = await confirm(
      context,
      title: 'Hapus catatan?',
      message: '"${note['judul']}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!confirmed) return;
    final ok = await runAction(
      context,
      () => Api.deleteFarmerNote(id),
      success: 'Catatan dihapus',
    );
    if (ok) _reload();
  }

  static const _filters = [
    ('all', 'Semua'),
    ('catatan', 'Catatan'),
    ('panen', 'Panen'),
    ('penjualan', 'Penjualan'),
    ('biaya', 'Biaya'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Catatan Panen'),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _openForm(),
      icon: const Icon(Icons.add),
      label: const Text('Catatan'),
    ),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: _filters.map((item) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(item.$2),
                  selected: _tipe == item.$1,
                  onSelected: (_) {
                    setState(() {
                      _tipe = item.$1;
                      _future = _load();
                    });
                  },
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _reload);
                }
                final notes = List<dynamic>.from(snapshot.data!['notes']);
                if (notes.isEmpty) {
                  return ListView(
                    children: const [
                      SizedBox(height: 80),
                      EmptyView(
                        icon: Icons.menu_book_outlined,
                        title: 'Belum ada catatan',
                        subtitle:
                            'Catat perawatan, panen, atau pengeluaran kebun.',
                      ),
                    ],
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  itemCount: notes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final note = Map<String, dynamic>.from(notes[index]);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${note['judul']}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                _typeChip('${note['tipe']}'),
                                PopupMenuButton<String>(
                                  icon: const Icon(
                                    Icons.more_vert,
                                    size: 18,
                                  ),
                                  onSelected: (value) {
                                    if (value == 'edit') _openForm(note);
                                    if (value == 'delete') _delete(note);
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Ubah'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text(
                                        'Hapus',
                                        style: TextStyle(
                                          color: Color(0xFFC0392B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              '${tanggal(note['tanggal'])}${note['nama_produk'] != null ? ' • ${note['nama_produk']}' : ''}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${note['catatan']}',
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    ),
  );

  Widget _typeChip(String type) {
    final label = _filters.firstWhere(
      (e) => e.$1 == type,
      orElse: () => ('catatan', 'Catatan'),
    ).$2;
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.primarySoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppTheme.primary,
        ),
      ),
    );
  }
}

class _NoteFormScreen extends StatefulWidget {
  final Map<String, dynamic>? note;
  final List<dynamic> products;

  const _NoteFormScreen({this.note, required this.products});

  @override
  State<_NoteFormScreen> createState() => _NoteFormScreenState();
}

class _NoteFormScreenState extends State<_NoteFormScreen> {
  final _form = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _catatan = TextEditingController();
  String _tipe = 'catatan';
  int? _productId;
  DateTime _tanggal = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    if (note != null) {
      _judul.text = '${note['judul'] ?? ''}';
      _catatan.text = '${note['catatan'] ?? ''}';
      _tipe = note['tipe']?.toString() ?? 'catatan';
      _productId = int.tryParse('${note['product_id'] ?? ''}');
      _tanggal = parseTanggal(note['tanggal']) ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    _judul.dispose();
    _catatan.dispose();
    super.dispose();
  }

  String get _dateText =>
      '${_tanggal.year.toString().padLeft(4, '0')}-${_tanggal.month.toString().padLeft(2, '0')}-${_tanggal.day.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final body = <String, dynamic>{
      'judul': _judul.text.trim(),
      'catatan': _catatan.text.trim(),
      'tipe': _tipe,
      'product_id': _productId,
      'tanggal': _dateText,
    };
    try {
      final id = int.tryParse('${widget.note?['id']}');
      if (id != null) {
        await Api.updateFarmerNote(id, body);
      } else {
        await Api.createFarmerNote(body);
      }
      if (!mounted) return;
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
      title: Text(widget.note == null ? 'Tambah catatan' : 'Ubah catatan'),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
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
              : const Text('Simpan catatan'),
        ),
      ),
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _judul,
            decoration: const InputDecoration(labelText: 'Judul'),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Judul wajib diisi'
                : null,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _tipe,
            decoration: const InputDecoration(labelText: 'Jenis catatan'),
            items: const [
              DropdownMenuItem(value: 'catatan', child: Text('Catatan')),
              DropdownMenuItem(value: 'panen', child: Text('Panen')),
              DropdownMenuItem(value: 'penjualan', child: Text('Penjualan')),
              DropdownMenuItem(value: 'biaya', child: Text('Biaya')),
            ],
            onChanged: (value) => setState(() => _tipe = value ?? 'catatan'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int?>(
            initialValue: _productId,
            decoration: const InputDecoration(
              labelText: 'Komoditas (opsional)',
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Tanpa komoditas'),
              ),
              ...widget.products.map((p) {
                final item = Map<String, dynamic>.from(p);
                return DropdownMenuItem<int?>(
                  value: int.tryParse('${item['id']}'),
                  child: Text('${item['nama_produk'] ?? 'Komoditas'}'),
                );
              }),
            ],
            onChanged: (value) => setState(() => _productId = value),
          ),
          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.event_outlined,
              color: AppTheme.primary,
            ),
            title: const Text('Tanggal'),
            subtitle: Text(tanggal(_tanggal)),
            trailing: const Icon(Icons.edit_outlined, size: 18),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _tanggal,
                firstDate: DateTime(2020),
                lastDate: DateTime(DateTime.now().year + 5),
              );
              if (picked != null) setState(() => _tanggal = picked);
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _catatan,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Isi catatan',
              alignLabelWithHint: true,
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Catatan wajib diisi'
                : null,
          ),
        ],
      ),
    ),
  );
}
