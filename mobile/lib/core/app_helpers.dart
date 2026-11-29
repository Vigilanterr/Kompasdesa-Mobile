import 'package:flutter/material.dart';

String rupiah(dynamic value) {
  final number = num.tryParse(value?.toString() ?? '') ?? 0;
  final text = number.toStringAsFixed(0);
  final chars = text.split('').reversed.toList();
  final parts = <String>[];
  for (var i = 0; i < chars.length; i += 3) {
    parts.add(chars.skip(i).take(3).toList().reversed.join());
  }
  return 'Rp${parts.reversed.join('.')}';
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<void> runAction(BuildContext context, Future<dynamic> Function() action,
    {VoidCallback? onSuccess}) async {
  try {
    await action();
    if (context.mounted) {
      showMessage(context, 'Berhasil');
      onSuccess?.call();
    }
  } catch (e) {
    if (context.mounted) showMessage(context, e.toString().replaceFirst('Exception: ', ''));
  }
}
