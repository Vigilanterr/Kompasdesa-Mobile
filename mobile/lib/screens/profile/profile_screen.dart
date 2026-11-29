import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../core/app_theme.dart';
import '../auth/auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>> future;
  @override
  void initState() { super.initState(); future = Api.profile(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil saya')),
    body: FutureBuilder<Map<String, dynamic>>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      final user = Map<String, dynamic>.from(snapshot.data?['user'] ?? {});
      return ListView(padding: const EdgeInsets.all(20), children: [
        const CircleAvatar(radius: 42, backgroundColor: AppTheme.green,
          child: Icon(Icons.person, color: Colors.white, size: 42)),
        const SizedBox(height: 16),
        Center(child: Text('${user['nama'] ?? '-'}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
        Center(child: Text('${user['email'] ?? ''}')),
        const SizedBox(height: 20),
        Card(color: Colors.white, child: Column(children: [
          ListTile(title: const Text('Nomor HP'), subtitle: Text('${user['no_hp'] ?? '-'}')),
          ListTile(title: const Text('Alamat'), subtitle: Text('${user['alamat'] ?? '-'}')),
          ListTile(title: const Text('Role'), subtitle: Text('${user['role'] ?? '-'}')),
        ])),
        const SizedBox(height: 20),
        OutlinedButton.icon(onPressed: () async {
          await Api.logout();
          if (!context.mounted) return;
          Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
        }, icon: const Icon(Icons.logout), label: const Text('Keluar')),
      ]);
    }),
  );
}
