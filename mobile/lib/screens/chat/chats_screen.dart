import 'package:flutter/material.dart';
import '../../services/api.dart';
import 'chat_detail_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});
  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  late Future<List<dynamic>> future;
  @override
  void initState() { super.initState(); future = Api.chats(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Percakapan')),
    body: FutureBuilder<List<dynamic>>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      final chats = snapshot.data ?? [];
      if (chats.isEmpty) return const Center(child: Text('Belum ada percakapan.'));
      return ListView.builder(itemCount: chats.length, itemBuilder: (_, i) {
        final c = Map<String, dynamic>.from(chats[i]);
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text('${c['partner_nama'] ?? 'Pengguna'}'),
          subtitle: Text('${c['last_message'] ?? 'Mulai percakapan'}', maxLines: 1),
          trailing: c['unread_count'] == 0 ? null : CircleAvatar(radius: 12,
            child: Text('${c['unread_count']}', style: const TextStyle(fontSize: 11))),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => ChatDetailScreen(roomId: c['id'], title: '${c['partner_nama'] ?? 'Chat'}'))),
        );
      });
    }),
  );
}
