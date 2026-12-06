import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/shared/notification_button.dart';
import 'harvest_detail_screen.dart';

class HarvestCalendarScreen extends StatefulWidget {
  const HarvestCalendarScreen({super.key});

  @override
  State<HarvestCalendarScreen> createState() => _HarvestCalendarScreenState();
}

class _HarvestCalendarScreenState extends State<HarvestCalendarScreen> {
  late Future<Map<String, dynamic>> _future = _load();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime.now();
  bool _listView = false;
  String _filter = 'all';
  String _sort = 'nearest';
  List<dynamic> _productCache = [];

  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  static const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _filters = [
    ('all', 'Semua'),
    ('today', 'Hari ini'),
    ('week', 'Minggu ini'),
    ('upcoming', 'Akan datang'),
    ('past', 'Sudah lewat'),
  ];

  Future<Map<String, dynamic>> _load() async {
    final user = await Api.savedUser;
    final farmerId = int.tryParse('${user?['id']}') ?? 0;
    final results = await Future.wait([
      Api.harvestSchedules(farmerId).catchError((_) => <dynamic>[]),
      Api.products().catchError((_) => <dynamic>[]),
    ]);
    final schedules = List<dynamic>.from(results[0]);
    final allProducts = List<dynamic>.from(results[1]);
    final products = allProducts
        .where(
          (p) =>
              Map<String, dynamic>.from(p)['farmer_id']?.toString() ==
              '$farmerId',
        )
        .toList();
    _productCache = products;
    return {'schedules': schedules, 'products': products, 'farmerId': farmerId};
  }

  static String key(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  DateTime? _dateOf(dynamic value) => parseTanggal(value);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Kalender panen'),
      actions: const [NotificationButton()],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: () => _showForm(null),
      child: const Icon(Icons.add),
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(error: snapshot.error!, onRetry: _reload);
        }
        final schedules = List<dynamic>.from(snapshot.data!['schedules']);
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => setState(
                      () => _month = DateTime(_month.year, _month.month - 1),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '${_months[_month.month - 1]} ${_month.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(
                      () => _month = DateTime(_month.year, _month.month + 1),
                    ),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  IconButton(
                    tooltip: 'Hari ini',
                    onPressed: () => setState(() {
                      final now = DateTime.now();
                      _month = DateTime(now.year, now.month);
                      _selected = now;
                    }),
                    icon: const Icon(Icons.today_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text(
                    'Tampilan',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Kalender'),
                    selected: !_listView,
                    onSelected: (_) => setState(() => _listView = false),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Daftar'),
                    selected: _listView,
                    onSelected: (_) => setState(() => _listView = true),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!_listView) _calendar(schedules) else const SizedBox.shrink(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _filters.map((f) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(f.$2),
                              selected: _filter == f.$1,
                              onSelected: (_) => setState(() => _filter = f.$1),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              DropdownButton<String>(
                value: _sort,
                isDense: true,
                items: const [
                  DropdownMenuItem(
                    value: 'nearest',
                    child: Text('Tanggal terdekat'),
                  ),
                  DropdownMenuItem(
                    value: 'farthest',
                    child: Text('Tanggal terjauh'),
                  ),
                  DropdownMenuItem(value: 'name', child: Text('Nama produk')),
                ],
                onChanged: (value) =>
                    setState(() => _sort = value ?? 'nearest'),
              ),
              const SizedBox(height: 8),
              _scheduleList(schedules),
            ],
          ),
        );
      },
    ),
  );

  Widget _calendar(List<dynamic> schedules) {
    final counts = <String, int>{};
    for (final raw in schedules) {
      final date = _dateOf(Map<String, dynamic>.from(raw)['tanggal']);
      if (date == null) continue;
      final k = key(date);
      counts[k] = (counts[k] ?? 0) + 1;
    }
    final first = DateTime(_month.year, _month.month, 1);
    final offset = first.weekday - 1;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final totalCells = ((offset + daysInMonth + 6) ~/ 7) * 7;
    final today = key(DateTime.now());
    final selectedKey = key(_selected);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppTheme.cardRadius,
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Row(
            children: _weekdays
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (context, index) {
              final day = index - offset + 1;
              if (day < 1 || day > daysInMonth) return const SizedBox.shrink();
              final date = DateTime(_month.year, _month.month, day);
              final k = key(date);
              final count = counts[k] ?? 0;
              final isToday = k == today;
              final isSelected = k == selectedKey;
              return InkWell(
                onTap: () => setState(() => _selected = date),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primary
                        : (isToday
                              ? AppTheme.primary.withValues(alpha: 0.08)
                              : null),
                    borderRadius: BorderRadius.circular(10),
                    border: isToday && !isSelected
                        ? Border.all(color: AppTheme.primary)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isToday || isSelected
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : (isToday
                                    ? AppTheme.primary
                                    : AppTheme.textPrimary),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(count > 3 ? 3 : count, (dot) {
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected ? AppTheme.gold : AppTheme.gold,
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (counts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Terpilih: ${tanggal(_selected)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _scheduleList(List<dynamic> schedules) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var items = schedules.where((raw) {
      final schedule = Map<String, dynamic>.from(raw);
      final date = _dateOf(schedule['tanggal']);
      if (date == null) return false;
      if (!_listView && key(date) != key(_selected)) return false;
      final d = DateTime(date.year, date.month, date.day);
      switch (_filter) {
        case 'today':
          return d == today;
        case 'week':
          return d.isAtSameMomentAs(today) ||
              (d.isAfter(today) && d.difference(today).inDays <= 7);
        case 'upcoming':
          return d.isAtSameMomentAs(today) || d.isAfter(today);
        case 'past':
          return d.isBefore(today);
        default:
          return true;
      }
    }).toList();

    items.sort((a, b) {
      final da =
          _dateOf(Map<String, dynamic>.from(a)['tanggal']) ?? DateTime(0);
      final db =
          _dateOf(Map<String, dynamic>.from(b)['tanggal']) ?? DateTime(0);
      if (_sort == 'name') {
        return '${Map<String, dynamic>.from(a)['nama_produk']}'.compareTo(
          '${Map<String, dynamic>.from(b)['nama_produk']}',
        );
      }
      return _sort == 'farthest' ? db.compareTo(da) : da.compareTo(db);
    });

    if (items.isEmpty) {
      return const EmptyView(
        icon: Icons.event_note_outlined,
        title: 'Tidak ada jadwal',
        subtitle: 'Tambahkan jadwal panen untuk tanggal ini.',
      );
    }
    return Column(
      children: items.map((raw) {
        final s = Map<String, dynamic>.from(raw);
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: AppTheme.radius,
              child: s['foto_produk'] != null
                  ? Image.network(
                      '${s['foto_produk']}',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.agriculture_outlined),
                    )
                  : const Icon(Icons.agriculture_outlined),
            ),
            title: Text(
              '${s['nama_produk'] ?? 'Produk'}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${tanggal(s['tanggal'])} • ${angka(s['estimasi_jumlah'])} ${s['satuan'] ?? ''}',
                ),
                const SizedBox(height: 4),
                StatusChip(status: '${s['status']}'),
              ],
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => HarvestDetailScreen(schedule: s),
                ),
              );
              if (updated == true) _reload();
            },
          ),
        );
      }).toList(),
    );
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
  }

  Future<void> _showForm(Map<String, dynamic>? schedule) async {
    final data = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            HarvestFormScreen(schedule: schedule, products: _productCache),
      ),
    );
    if (data != null) _reload();
  }
}
