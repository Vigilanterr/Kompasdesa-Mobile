import 'package:flutter/material.dart';

import '../../core/app_helpers.dart';
import '../../core/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../services/api.dart';
import './chat/chat_detail_screen.dart';
import './chat/chats_screen.dart';
import './negotiation/negotiation_detail_screen.dart';
import '../user/orders/user_orders_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<dynamic>> _future = Api.notifications();
  String? _type;
  bool _busy = false;

  static const _filters = [
    ('all', 'Semua'),
    ('order', 'Pesanan'),
    ('payment', 'Pembayaran'),
    ('negotiation', 'Negosiasi'),
    ('chat', 'Pesan'),
    ('review', 'Ulasan'),
    ('harvest', 'Panen'),
    ('system', 'Sistem'),
  ];

  Future<void> _load() async {
    setState(() => _future = Api.notifications(type: _type));
  }

  Future<void> _markAll() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final ok = await runAction(
      context,
      Api.markAllNotificationsRead,
      success: l10n.notif_markedAllRead,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) _load();
  }

  Future<void> _open(Map<String, dynamic> item) async {
    final l10n = AppLocalizations.of(context);
    if (item['is_read'] != true) {
      await Api.markNotificationRead(int.tryParse('${item['id']}') ?? 0);
    }
    final data = item['data'] is Map
        ? Map<String, dynamic>.from(item['data'])
        : <String, dynamic>{};
    if (!mounted) return;
    final roomId = int.tryParse('${data['room_id'] ?? ''}');
    final orderId = int.tryParse('${data['order_id'] ?? ''}');
    final negotiationId = int.tryParse('${data['negotiation_id'] ?? ''}');
    if (roomId != null) {
      final room = await Api.chatRoom(roomId);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            roomId: roomId,
            title:
                '${room['farmer_nama'] ?? room['buyer_nama'] ?? l10n.profile_chats}',
          ),
        ),
      );
    } else if (negotiationId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NegotiationDetailScreen(id: negotiationId),
        ),
      );
    } else if (orderId != null ||
        item['type'] == 'order' ||
        item['type'] == 'payment') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const UserOrdersScreen()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ChatsScreen()),
      );
    }
    _load();
  }

  IconData _iconFor(String? type) {
    switch (type) {
      case 'order':
        return Icons.receipt_long_outlined;
      case 'payment':
        return Icons.payment_outlined;
      case 'negotiation':
        return Icons.handshake_outlined;
      case 'chat':
        return Icons.chat_bubble_outline;
      case 'review':
        return Icons.star_border;
      case 'harvest':
        return Icons.agriculture_outlined;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filters = _filters;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notif_title),
        actions: [
          IconButton(
            onPressed: _busy ? null : _markAll,
            tooltip: l10n.notif_markAllRead,
            icon: const Icon(Icons.done_all_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: filters.map((entry) {
                final selected =
                    _type == entry.$1 || (_type == null && entry.$1 == 'all');
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(entry.$2),
                    selected: selected,
                    onSelected: (_) => setState(() {
                      _type = entry.$1 == 'all' ? null : entry.$1;
                      _load();
                    }),
                  ),
                );
              }).toList(),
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
                  final items = snapshot.data ?? [];
                  if (items.isEmpty) {
                    return EmptyView(
                      icon: Icons.notifications_none_outlined,
                      title: l10n.notif_empty,
                      subtitle: l10n.notif_emptySubtitle,
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = Map<String, dynamic>.from(items[index]);
                      final unread = item['is_read'] != true;
                      return Card(
                        color: unread ? const Color(0xFFF1F7F3) : Colors.white,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primary.withValues(
                              alpha: 0.10,
                            ),
                            child: Icon(
                              _iconFor(item['type']),
                              size: 20,
                              color: AppTheme.primary,
                            ),
                          ),
                          title: Text(
                            '${item['title'] ?? l10n.notif_title}',
                            style: TextStyle(
                              fontWeight: unread
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 3),
                              Text('${item['body'] ?? ''}', maxLines: 2),
                              const SizedBox(height: 4),
                              Text(
                                tanggalWaktu(item['created_at']),
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                          isThreeLine: true,
                          trailing: unread
                              ? Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.gold,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              : null,
                          onTap: () => _open(item),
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
}
