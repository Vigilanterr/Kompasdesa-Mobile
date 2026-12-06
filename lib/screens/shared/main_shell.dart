import 'package:flutter/material.dart';

import '../../services/api.dart';
import '../farmer/farmer_shell.dart';
import '../shared/onboarding_screen.dart';
import '../user/user_shell.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  String? _role;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    final valid = await Api.hasSession;
    final role = valid ? await Api.role : null;
    if (!mounted) return;
    if (role != 'petani' && role != 'pembeli') {
      await Api.logout();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
      return;
    }
    setState(() {
      _role = role;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _role == 'petani' ? const FarmerShell() : const UserShell();
  }
}
