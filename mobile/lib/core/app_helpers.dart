import 'package:flutter/material.dart';

import '../core/app_theme.dart';

String rupiah(dynamic value) {
  final number = num.tryParse(value?.toString() ?? '') ?? 0;
  final negative = number < 0;
  final digits = number.abs().toStringAsFixed(0);
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}Rp$buffer';
}

String angka(dynamic value) => (num.tryParse(value?.toString() ?? '') ?? 0)
    .toStringAsFixed(0)
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');

String _dua(int value) => value.toString().padLeft(2, '0');

DateTime? parseTanggal(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  final text = value.toString().trim();
  if (text.isEmpty) return null;
  return DateTime.tryParse(text) ??
      DateTime.tryParse(text.replaceFirst(' ', 'T'));
}

String tanggal(dynamic value, {bool withYear = true}) {
  final date = parseTanggal(value);
  if (date == null) return '-';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]}${withYear ? ' ${date.year}' : ''}';
}

String jam(dynamic value) {
  final date = parseTanggal(value);
  if (date == null) return '';
  return '${_dua(date.hour)}:${_dua(date.minute)}';
}

String tanggalWaktu(dynamic value) {
  final date = parseTanggal(value);
  if (date == null) return '-';
  return '${tanggal(value)}, ${jam(value)}';
}

String pesanError(Object error) {
  var text = error.toString();
  if (text.startsWith('Exception: ')) text = text.substring(11);
  if (text.startsWith('ApiException: ')) text = text.substring(14);
  const known = [
    'Session berakhir. Silakan masuk kembali.',
    'Koneksi ke server gagal. Periksa jaringan Anda.',
    'Server tidak merespons. Coba lagi nanti.',
  ];
  if (known.contains(text)) return text;
  if (text.length > 140) return 'Permintaan gagal. Silakan coba lagi.';
  return text.isEmpty ? 'Permintaan gagal. Silakan coba lagi.' : text;
}

void showMessage(BuildContext context, String message, {bool error = false}) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? const Color(0xFFC0392B) : AppTheme.darkGreen,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppTheme.radius),
      ),
    );
}

Future<bool> runAction(
  BuildContext context,
  Future<dynamic> Function() action, {
  String success = 'Berhasil',
}) async {
  try {
    await action();
    showMessage(context, success);
    return true;
  } catch (e) {
    showMessage(context, pesanError(e), error: true);
    return false;
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Ya',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      shape: const RoundedRectangleBorder(borderRadius: AppTheme.cardRadius),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: danger
                ? const Color(0xFFC0392B)
                : AppTheme.primary,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

class LoadingView extends StatelessWidget {
  final String message;
  const LoadingView({super.key, this.message = 'Memuat data...'});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(color: AppTheme.primary),
        const SizedBox(height: 14),
        Text(
          message,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
      ],
    ),
  );
}

class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 46,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(height: 14),
          Text(
            pesanError(error),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyView({
    super.key,
    this.icon = Icons.inbox_outlined,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: AppTheme.softBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          if (onAction != null) ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel ?? 'Tambah'),
            ),
          ],
        ],
      ),
    ),
  );
}
