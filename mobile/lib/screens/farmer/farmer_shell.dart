import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import 'home/farmer_home_screen.dart';
import 'products/farmer_products_screen.dart';
import 'harvest/harvest_calendar_screen.dart';
import 'orders/farmer_orders_screen.dart';
import 'profile/farmer_profile_screen.dart';

class FarmerShell extends StatefulWidget {
  const FarmerShell({super.key});

  @override
  State<FarmerShell> createState() => _FarmerShellState();
}

class _FarmerShellState extends State<FarmerShell> {
  int _index = 0;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: 'Beranda',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2),
      label: 'Produk',
    ),
    NavigationDestination(
      icon: Icon(Icons.event_note_outlined),
      selectedIcon: Icon(Icons.event_note),
      label: 'Panen',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: 'Pesanan',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Profil',
    ),
  ];

  static final _pages = [
    FarmerHomeScreen(),
    FarmerProductsScreen(),
    HarvestCalendarScreen(),
    FarmerOrdersScreen(),
    FarmerProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: _index, children: _pages),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: (value) => setState(() => _index = value),
      destinations: _destinations,
      backgroundColor: Colors.white,
      indicatorColor: AppTheme.primary.withValues(alpha: 0.10),
    ),
  );
}
