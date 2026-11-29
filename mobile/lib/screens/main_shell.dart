import 'package:flutter/material.dart';
import '../services/api.dart';
import '../widgets/app_navbar.dart';
import 'buyer/buyer_home.dart';
import 'farmer/farmer_home.dart';
import 'commerce/cart_screen.dart';
import 'commerce/orders_screen.dart';
import 'chat/chats_screen.dart';
import 'profile/profile_screen.dart';
import 'farmer/farmer_products_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;
  Map<String, dynamic>? user;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadUser();
  }

  Future<void> loadUser() async {
    user = await Api.savedUser;
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final role = user?['role']?.toString() ?? 'pembeli';
    final farmer = role == 'petani';
    final pages = farmer
      ? [const FarmerHome(), const FarmerProductsScreen(), const OrdersScreen(), const ChatsScreen(), const ProfileScreen()]
      : [const BuyerHome(), const CartScreen(), const OrdersScreen(), const ChatsScreen(), const ProfileScreen()];
    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: AppNavbar(role: role, index: index,
        onChanged: (value) => setState(() => index = value)),
    );
  }
}
