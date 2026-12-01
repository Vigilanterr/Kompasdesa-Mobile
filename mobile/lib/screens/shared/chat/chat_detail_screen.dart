import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import 'chat_offer_sheet.dart';
import '../negotiation/negotiation_detail_screen.dart';

class ChatDetailScreen extends StatefulWidget {
  final int roomId;
  final String title;
  final Map<String, dynamic>? product;

  const ChatDetailScreen({
    super.key,
    required this.roomId,
    required this.title,
    this.product,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _controller = TextEditingController();
  late Future<Map<String, dynamic>> _future = Api.messages(widget.roomId);
  int? _myId;
  int? _farmerId;

  @override
  void initState() {
    super.initState();
    Api.savedUser.then((user) {
      if (mounted) setState(() => _myId = int.tryParse('${user?['id']}'));
    });
    Api.chatRoom(widget.roomId)
        .then((room) {
          if (mounted) {
            setState(() => _farmerId = int.tryParse('${room['farmer_id']}'));
          }
        })
        .catchError((_) {});
    Api.markChatRead(widget.roomId).catchError((_) {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _future = Api.messages(widget.roomId));
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    final ok = await runAction(
      context,
      () => Api.sendMessage(widget.roomId, text),
      success: 'Pesan terkirim',
    );
    if (ok) _reload();
  }

  Future<void> _openOffer() async {
    final role = await Api.role;
    if (!mounted) return;
    if (role != 'pembeli') {
      showMessage(
        context,
        'Hanya pembeli yang dapat mengirim penawaran',
        error: true,
      );
      return;
    }
    final farmerId = _farmerId ?? 0;
    if (farmerId == 0) {
      showMessage(context, 'Percakapan belum siap', error: true);
      return;
    }
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          ChatOfferSheet(farmerId: farmerId, initialProduct: widget.product),
    );
    if (result == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
      actions: [
        IconButton(
          onPressed: _farmerId == null ? null : _openOffer,
          icon: const Icon(Icons.handshake_outlined),
          tooltip: 'Kirim penawaran',
        ),
      ],
    ),
    body: Column(
      children: [
        Expanded(
          child: FutureBuilder<Map<String, dynamic>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (snapshot.hasError) {
                return ErrorView(error: snapshot.error!, onRetry: _reload);
              }
              final messages = List<dynamic>.from(snapshot.data!['messages']);
              if (messages.isEmpty) {
                return const EmptyView(
                  icon: Icons.chat_bubble_outline,
                  title: 'Belum ada pesan',
                  subtitle: 'Mulai percakapan dengan mengirim pesan.',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = Map<String, dynamic>.from(messages[index]);
                  return _MessageBubble(
                    message: message,
                    mine:
                        _myId != null &&
                        int.tryParse('${message['sender_id']}') == _myId,
                    onNegotiationTap: () async {
                      final id = int.tryParse('${message['negotiation_id']}');
                      if (id == null) return;
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NegotiationDetailScreen(id: id),
                        ),
                      );
                      _reload();
                    },
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Tulis pesan...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _send,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppTheme.radius,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  child: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _MessageBubble extends StatelessWidget {
  final Map<String, dynamic> message;
  final bool mine;
  final VoidCallback onNegotiationTap;

  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.onNegotiationTap,
  });

  @override
  Widget build(BuildContext context) {
    final type = message['message_type']?.toString();
    final card = message['negotiation_card'] is Map
        ? Map<String, dynamic>.from(message['negotiation_card'])
        : null;
    final align = mine ? Alignment.centerRight : Alignment.centerLeft;
    final color = mine ? AppTheme.primary : Colors.white;
    final textColor = mine ? Colors.white : AppTheme.textPrimary;
    return Align(
      alignment: align,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: type == 'system' ? AppTheme.softBackground : color,
          borderRadius: BorderRadius.circular(14),
          border: mine ? null : Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (card != null) ...[
              InkWell(
                onTap: onNegotiationTap,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: mine
                        ? Colors.white.withValues(alpha: 0.12)
                        : AppTheme.softBackground,
                    borderRadius: AppTheme.radius,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Penawaran ${rupiah(card['price'])}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: textColor,
                        ),
                      ),
                      Text(
                        '${angka(card['quantity'])} ${card['unit'] ?? ''} • ${rupiah(card['total'])}',
                        style: TextStyle(
                          fontSize: 11,
                          color: textColor.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      StatusChip(status: card['status']?.toString()),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
            Text(
              '${message['message'] ?? ''}',
              style: TextStyle(color: textColor, fontSize: 14),
            ),
            if (message['created_at'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  jam(message['created_at']),
                  style: TextStyle(
                    fontSize: 10,
                    color: textColor.withValues(alpha: 0.65),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
