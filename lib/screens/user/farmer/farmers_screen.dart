import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../services/api.dart';
import '../../../widgets/shared/common.dart';
import 'farmer_store_screen.dart';

class FarmersScreen extends StatefulWidget {
  const FarmersScreen({super.key});
  @override
  State<FarmersScreen> createState() => _FarmersScreenState();
}

class _FarmersScreenState extends State<FarmersScreen> {
  final _controller = TextEditingController();
  late Future<List<dynamic>> _future = Api.farmers();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() => _future = Api.farmers(search: _controller.text.trim()));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cari Petani')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              hintText: 'Cari nama petani...',
              prefixIcon: const Icon(Icons.search_outlined),
              suffixIcon: IconButton(
                onPressed: _search,
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _search,
            child: FutureBuilder<List<dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _search);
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
                  padding: const EdgeInsets.all(16),
                  itemCount: farmers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final farmer = Map<String, dynamic>.from(farmers[index]);
                    final id = int.tryParse('${farmer['id']}') ?? 0;
                    return Card(
                      child: ListTile(
                        leading: UserAvatar(
                          imageUrl: farmer['profile_image']?.toString(),
                          name: '${farmer['nama'] ?? '?'}',
                        ),
                        title: Text(
                          '${farmer['nama'] ?? 'Petani'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text('Petani'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FarmerStoreScreen(farmerId: id),
                          ),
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
}
