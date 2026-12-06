import 'package:flutter/material.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../services/api.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';
import '../../../widgets/farmer/farmer_ui.dart';

class FarmerAchievementsScreen extends StatefulWidget {
  const FarmerAchievementsScreen({super.key});

  @override
  State<FarmerAchievementsScreen> createState() =>
      _FarmerAchievementsScreenState();
}

class _FarmerAchievementsScreenState extends State<FarmerAchievementsScreen> {
  late Future<Map<String, dynamic>> _future = Api.farmerAchievements();

  static const _icons = <String, IconData>{
    'sale': Icons.shopping_bag_outlined,
    'ten': Icons.workspace_premium_outlined,
    'hundred': Icons.emoji_events_outlined,
    'revenue': Icons.payments_outlined,
    'catalog': Icons.inventory_2_outlined,
    'harvest': Icons.agriculture_outlined,
    'chat': Icons.chat_bubble_outline,
    'star': Icons.star_outline,
    'profile': Icons.person_outline,
  };

  String _progressLabel(Map<String, dynamic> item) {
    final unit = '${item['unit'] ?? ''}';
    final progress = num.tryParse('${item['progress']}') ?? 0;
    final target = num.tryParse('${item['target']}') ?? 0;
    if (unit == 'rupiah') {
      return '${compactRupiah(progress)} / ${compactRupiah(target)}';
    }
    return '${angka(progress)} / ${angka(target)} $unit';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: const Text('Pencapaian'),
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snapshot.hasError) {
          return ErrorView(
            error: snapshot.error!,
            onRetry: () => setState(() => _future = Api.farmerAchievements()),
          );
        }
        final data = snapshot.data!;
        final achievements = List<dynamic>.from(data['achievements'] ?? []);
        final summary = data['summary'] is Map
            ? Map<String, dynamic>.from(data['summary'])
            : <String, dynamic>{};
        final achieved = num.tryParse('${summary['achieved']}') ?? 0;
        final total = num.tryParse('${summary['total']}') ?? 1;
        final percent = total > 0 ? (achieved / total) * 100 : 0;

        return RefreshIndicator(
          onRefresh: () async {
            setState(() => _future = Api.farmerAchievements());
            await _future;
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryDark, AppTheme.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: AppTheme.cardRadius,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.emoji_events_outlined,
                      color: AppTheme.gold,
                      size: 32,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${angka(achieved)} dari ${angka(total)} tercapai',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (percent / 100).clamp(0, 1),
                        minHeight: 8,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.gold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${percent.toStringAsFixed(0)}% perjalanan toko Anda',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ...achievements.map((raw) {
                final item = Map<String, dynamic>.from(raw);
                final isAchieved = item['achieved'] == true;
                final pct = num.tryParse('${item['percent']}') ?? 0;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppTheme.cardRadius,
                    border: Border.all(
                      color: isAchieved
                          ? AppTheme.gold.withValues(alpha: 0.6)
                          : AppTheme.border,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isAchieved
                              ? AppTheme.gold.withValues(alpha: 0.18)
                              : AppTheme.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _icons['${item['icon']}'] ??
                              Icons.emoji_events_outlined,
                          color: isAchieved
                              ? const Color(0xFF9A6B0B)
                              : AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item['title']}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (isAchieved)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.gold.withValues(
                                        alpha: 0.18,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Text(
                                      'Tercapai',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF9A6B0B),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item['description']}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            FarmerProgress(
                              percent: pct.toDouble(),
                              color: isAchieved
                                  ? AppTheme.gold
                                  : AppTheme.primary,
                              height: 6,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _progressLabel(item),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    ),
  );
}
