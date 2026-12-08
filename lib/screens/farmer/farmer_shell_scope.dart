import 'package:flutter/widgets.dart';

class FarmerShellScope extends InheritedWidget {
  final VoidCallback openDrawer;

  const FarmerShellScope({
    super.key,
    required this.openDrawer,
    required super.child,
  });

  static FarmerShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FarmerShellScope>();

  @override
  bool updateShouldNotify(FarmerShellScope oldWidget) =>
      oldWidget.openDrawer != openDrawer;
}
