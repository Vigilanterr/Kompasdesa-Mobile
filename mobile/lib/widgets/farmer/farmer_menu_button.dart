import 'package:flutter/material.dart';

import '../../screens/farmer/farmer_shell_scope.dart';

class FarmerMenuButton extends StatelessWidget {
  const FarmerMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = FarmerShellScope.maybeOf(context);
    if (scope == null) return const BackButton();
    return IconButton(
      onPressed: scope.openDrawer,
      icon: const Icon(Icons.menu),
      tooltip: 'Menu',
    );
  }
}
