import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../services/api.dart';
import '../../widgets/shared/common.dart';
import '../shared/chat/chats_screen.dart';
import '../shared/negotiation/negotiations_screen.dart';
import '../shared/notifications_screen.dart';
import 'achievements/farmer_achievements_screen.dart';
import 'analytics/farmer_analytics_screen.dart';
import 'buyers/farmer_buyers_screen.dart';
import 'commodities/farmer_commodities_screen.dart';
import 'dashboard/farmer_dashboard_screen.dart';
import 'farmer_shell_scope.dart';
import 'guide/farmer_guide_screen.dart';
import 'harvest/harvest_calendar_screen.dart';
import 'notes/farmer_notes_screen.dart';
import 'orders/farmer_orders_screen.dart';
import 'price_history/farmer_price_history_screen.dart';
import 'profile/farmer_profile_screen.dart';
import 'reviews/farmer_reviews_screen.dart';
import 'sales/farmer_sales_screen.dart';
import 'stock/farmer_stock_screen.dart';
import 'target/farmer_target_screen.dart';

class FarmerShell extends StatefulWidget {
  const FarmerShell({super.key});

  @override
  State<FarmerShell> createState() => _FarmerShellState();
}

class _MenuEntry {
  final String label;
  final IconData icon;
  final int? tab;
  final WidgetBuilder? builder;

  const _MenuEntry(this.label, this.icon, {this.tab, this.builder});
}

class _MenuGroup {
  final String title;
  final List<_MenuEntry> items;
  const _MenuGroup(this.title, this.items);
}

class _FarmerShellState extends State<FarmerShell> {
  final _scaffold = GlobalKey<ScaffoldState>();
  int _index = 0;
  WidgetBuilder? _override;
  String _selectedLabel = 'Dashboard';

  static final List<WidgetBuilder> _tabs = [
    (_) => const FarmerDashboardScreen(),
    (_) => const FarmerOrdersScreen(),
    (_) => const FarmerCommoditiesScreen(),
    (_) => const HarvestCalendarScreen(),
    (_) => const FarmerProfileScreen(),
  ];

  static const _bottomLabels = [
    'Dashboard',
    'Pesanan',
    'Komoditas',
    'Panen',
    'Profil',
  ];

  List<_MenuGroup> get _groups => [
    const _MenuGroup('Utama', [
      _MenuEntry('Dashboard', Icons.dashboard_outlined, tab: 0),
      _MenuEntry('Analitik', Icons.insights_outlined, tab: -1),
    ]),
    _MenuGroup('Penjualan', [
      const _MenuEntry('Pesanan Masuk', Icons.receipt_long_outlined, tab: 1),
      _MenuEntry(
        'Riwayat Penjualan',
        Icons.history,
        builder: (_) => const FarmerSalesScreen(),
      ),
      _MenuEntry(
        'Pembeli',
        Icons.groups_outlined,
        builder: (_) => const FarmerBuyersScreen(),
      ),
    ]),
    _MenuGroup('Katalog & Panen', [
      const _MenuEntry('Komoditas', Icons.inventory_2_outlined, tab: 2),
      _MenuEntry(
        'Stok',
        Icons.warehouse_outlined,
        builder: (_) => const FarmerStockScreen(),
      ),
      const _MenuEntry('Kalender Panen', Icons.event_note_outlined, tab: 3),
      _MenuEntry(
        'Catatan Panen',
        Icons.menu_book_outlined,
        builder: (_) => const FarmerNotesScreen(),
      ),
    ]),
    _MenuGroup('Interaksi', [
      _MenuEntry(
        'Chat',
        Icons.chat_bubble_outline,
        builder: (_) => const ChatsScreen(),
      ),
      _MenuEntry(
        'Negosiasi',
        Icons.handshake_outlined,
        builder: (_) => const NegotiationsScreen(),
      ),
      _MenuEntry(
        'Ulasan',
        Icons.star_outline,
        builder: (_) => const FarmerReviewsScreen(),
      ),
      _MenuEntry(
        'Notifikasi',
        Icons.notifications_none,
        builder: (_) => const NotificationsScreen(),
      ),
    ]),
    _MenuGroup('Pengembangan', [
      _MenuEntry(
        'Pencapaian',
        Icons.emoji_events_outlined,
        builder: (_) => const FarmerAchievementsScreen(),
      ),
      _MenuEntry(
        'Target Penjualan',
        Icons.flag_outlined,
        builder: (_) => const FarmerTargetScreen(),
      ),
      _MenuEntry(
        'Riwayat Harga',
        Icons.show_chart,
        builder: (_) => const FarmerPriceHistoryScreen(),
      ),
    ]),
    _MenuGroup('Akun', [
      const _MenuEntry('Profil', Icons.person_outline, tab: 4),
      _MenuEntry(
        'Panduan',
        Icons.menu_book_outlined,
        builder: (_) => const FarmerGuideScreen(),
      ),
      _MenuEntry(
        'Bantuan',
        Icons.help_outline,
        builder: (_) => const FarmerGuideScreen(showHelp: true),
      ),
    ]),
  ];

  void _select(_MenuEntry entry) {
    Navigator.of(context).pop();
    setState(() {
      _selectedLabel = entry.label;
      if (entry.tab != null && entry.tab! >= 0) {
        _index = entry.tab!;
        _override = null;
      } else if (entry.tab == -1) {
        _index = 0;
        _override = (_) => const FarmerAnalyticsScreen();
      } else {
        _override = entry.builder;
      }
    });
  }

  void _selectTab(int index) {
    setState(() {
      _index = index;
      _override = null;
      _selectedLabel = _bottomLabels[index];
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = _override == null ? _tabs[_index](context) : _override!(context);
    return FarmerShellScope(
      openDrawer: () => _scaffold.currentState?.openDrawer(),
      child: Scaffold(
        key: _scaffold,
        drawer: _drawer(context),
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Pesanan',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Komoditas',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_note_outlined),
              selectedIcon: Icon(Icons.event_note),
              label: 'Panen',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawer(BuildContext context) => Drawer(
    child: Column(
      children: [
        _DrawerHeader(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              for (final group in _groups) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                  child: Text(
                    group.title.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                for (final entry in group.items)
                  ListTile(
                    dense: true,
                    selected: _selectedLabel == entry.label,
                    selectedTileColor: AppTheme.primarySoft,
                    leading: Icon(
                      entry.icon,
                      size: 20,
                      color: _selectedLabel == entry.label
                          ? AppTheme.primary
                          : AppTheme.textSecondary,
                    ),
                    title: Text(
                      entry.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: _selectedLabel == entry.label
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                    onTap: () => _select(entry),
                  ),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    ),
  );
}

class _DrawerHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 52, 20, 20),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [AppTheme.primaryDark, AppTheme.primary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: FutureBuilder<Map<String, dynamic>?>(
      future: Api.savedUser,
      builder: (context, snapshot) {
        final user = snapshot.data ?? <String, dynamic>{};
        final name = '${user['nama'] ?? 'Petani'}';
        return Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24, width: 2),
              ),
              child: UserAvatar(
                imageUrl: user['profile_image']?.toString(),
                name: name,
                radius: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${user['email'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Petani',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
