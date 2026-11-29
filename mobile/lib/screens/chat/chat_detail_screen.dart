import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_helpers.dart';
import '../../core/app_theme.dart';

class ChatDetailScreen extends StatefulWidget {
  final int roomId;
  final String title;
  const ChatDetailScreen({super.key, required this.roomId, required this.title});
  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final message = TextEditingController();
  late Future<List<dynamic>> future;
  @override
  void initState() { super.initState(); future = Api.messages(widget.roomId); Api.markChatRead(widget.roomId); }
  Future<void> reload() async => setState(() => future = Api.messages(widget.roomId));

  Future<void> send() async {
    if (message.text.trim().isEmpty) return;
    final text = message.text.trim();
    message.clear();
    await runAction(context, () => Api.sendMessage(widget.roomId, text), onSuccess: reload);
  }

  @override
  void dispose() { message.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: Column(children: [
      Expanded(child: FutureBuilder<List<dynamic>>(future: future, builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        final list = snapshot.data ?? [];
        return ListView.builder(reverse: false, padding: const EdgeInsets.all(14),
          itemCount: list.length, itemBuilder: (_, i) {
            final m = Map<String, dynamic>.from(list[i]);
            return Align(alignment: Alignment.centerLeft, child: Container(
              margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Text('${m['message'] ?? ''}')));
          });
      })),
      SafeArea(child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
        Expanded(child: TextField(controller: message, decoration: const InputDecoration(hintText: 'Tulis pesan...'))),
        const SizedBox(width: 8),
        IconButton(onPressed: send, icon: const Icon(Icons.send, color: AppTheme.green)),
      ]))),
    ]),
  );
}
