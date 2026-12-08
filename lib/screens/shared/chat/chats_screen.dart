import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import '../../../widgets/shared/notification_button.dart';
import 'chat_detail_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  late Future<List<dynamic>> _future = Api.chats();
  String _query = '';
  bool _unreadOnly = false;

  Future<void> _load() => _loadWith(setState);
  Future<void> _loadWith(void Function(VoidCallback) setter) async {
    setter(() => _future = Api.chats());
  }

  Future<void> _openFarmerSearch() async {
    final role = await Api.role;
    if (!mounted) return;
    if (role != 'pembeli') {
      showMessage(
        context,
        'Pencarian petani hanya untuk pembeli.',
        error: true,
      );
      return;
    }
    final farmer = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FarmerSearchSheet(),
    );
    if (farmer == null) return;
    final id = int.tryParse('${farmer['id']}');
    if (id == null) return;
    try {
      final chat = await Api.startChatWithFarmer(id);
      if (!mounted) return;
      final roomId = int.tryParse('${chat['id']}');
      if (roomId == null) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            roomId: roomId,
            title: '${farmer['nama'] ?? 'Petani'}',
          ),
        ),
      );
      _load();
    } catch (e) {
      if (mounted) showMessage(context, pesanError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Percakapan'),
      actions: [
        IconButton(
          onPressed: _openFarmerSearch,
          icon: const Icon(Icons.person_search_outlined),
          tooltip: 'Cari petani',
        ),
        const NotificationButton(),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: (value) => setState(() => _query = value.toLowerCase()),
            decoration: const InputDecoration(
              hintText: 'Cari nama atau pesan...',
              prefixIcon: Icon(Icons.search_outlined),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FilterChip(
              label: const Text('Belum dibaca'),
              selected: _unreadOnly,
              onSelected: (value) => setState(() => _unreadOnly = value),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: FutureBuilder<List<dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _load);
                }
                final all = snapshot.data ?? [];
                final items = all.where((raw) {
                  final c = Map<String, dynamic>.from(raw);
                  final text =
                      '${c['partner_nama'] ?? ''} ${c['last_message'] ?? ''}'
                          .toLowerCase();
                  final unread =
                      (num.tryParse('${c['unread_count'] ?? 0}') ?? 0) > 0;
                  return text.contains(_query) && (!_unreadOnly || unread);
                }).toList();
                if (items.isEmpty) {
                  return const EmptyView(
                    icon: Icons.chat_bubble_outline,
                    title: 'Belum ada percakapan',
                    subtitle: 'Buka detail produk untuk memulai negosiasi dengan petani.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final c = Map<String, dynamic>.from(items[index]);
                    final unread =
                        (num.tryParse('${c['unread_count'] ?? 0}') ?? 0)
                            .toInt();
                    final card = c['last_message_card'] is Map
                        ? Map<String, dynamic>.from(c['last_message_card'])
                        : null;
                    return Card(
                      child: ListTile(
                        leading: UserAvatar(
                          name: '${c['partner_nama'] ?? '?'}',
                        ),
                        title: Text(
                          '${c['partner_nama'] ?? 'Pengguna'}',
                          style: TextStyle(
                            fontWeight: unread > 0
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 3),
                            if (card != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary.withValues(
                                    alpha: 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Penawaran ${rupiah(card['price'])} / ${card['unit'] ?? ''}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            Text(
                              '${c['last_message'] ?? 'Mulai percakapan'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (c['last_message_at'] != null)
                              Text(
                                tanggalWaktu(c['last_message_at']),
                                style: const TextStyle(fontSize: 10),
                              ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: unread > 0
                            ? CircleAvatar(
                                radius: 12,
                                backgroundColor: AppTheme.primary,
                                child: Text(
                                  '$unread',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.chevron_right),
                        onTap: () async {
                          final roomId = int.tryParse('${c['id']}');
                          if (roomId == null) return;
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatDetailScreen(
                                roomId: roomId,
                                title: '${c['partner_nama'] ?? 'Percakapan'}',
                              ),
                            ),
                          );
                          _load();
                        },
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
}

class _FarmerSearchSheet extends StatefulWidget {
  const _FarmerSearchSheet();

  @override
  State<_FarmerSearchSheet> createState() => _FarmerSearchSheetState();
}

class _FarmerSearchSheetState extends State<_FarmerSearchSheet> {
  final _controller = TextEditingController();
  late Future<List<dynamic>> _future = Api.farmers();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.72,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              onChanged: (value) =>
                  setState(() => _future = Api.farmers(search: value.trim())),
              decoration: const InputDecoration(
                hintText: 'Cari nama petani...',
                prefixIcon: Icon(Icons.search_outlined),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    error: snapshot.error!,
                    onRetry: () => setState(
                      () => _future = Api.farmers(
                        search: _controller.text.trim(),
                      ),
                    ),
                  );
                }
                final farmers = snapshot.data ?? [];
                if (farmers.isEmpty) {
                  return const EmptyView(
                    icon: Icons.search_off_outlined,
                    title: 'Petani tidak ditemukan',
                    subtitle: 'Coba kata kunci lain.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: farmers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final farmer = Map<String, dynamic>.from(farmers[index]);
                    return Card(
                      child: ListTile(
                        leading: UserAvatar(name: '${farmer['nama'] ?? '?'}'),
                        title: Text('${farmer['nama'] ?? 'Petani'}'),
                        subtitle: const Text('Petani'),
                        trailing: const Icon(Icons.chat_outlined),
                        onTap: () => Navigator.pop(context, farmer),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
