import 'package:flutter/material.dart';

import '../../core/app_helpers.dart';
import '../../core/app_theme.dart';

class FarmerStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  final VoidCallback? onTap;
  final String? hint;

  const FarmerStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.onTap,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppTheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: AppTheme.cardRadius,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: AppTheme.cardRadius,
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: tint, size: 18),
                ),
                const Spacer(),
                if (onTap != null)
                  Icon(
                    Icons.arrow_outward,
                    size: 14,
                    color: AppTheme.textSecondary.withValues(alpha: 0.6),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  hint!,
                  style: TextStyle(fontSize: 10, color: tint),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FarmerSectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget child;
  final EdgeInsets padding;

  const FarmerSectionCard({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: AppTheme.cardRadius,
      border: Border.all(color: AppTheme.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onAction != null)
              TextButton(
                onPressed: onAction,
                child: Text(actionLabel ?? 'Lihat'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class FarmerProgress extends StatelessWidget {
  final double percent;
  final Color? color;
  final double height;

  const FarmerProgress({
    super.key,
    required this.percent,
    this.color,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: LinearProgressIndicator(
      value: (percent / 100).clamp(0, 1),
      minHeight: height,
      backgroundColor: AppTheme.primarySoft,
      valueColor: AlwaysStoppedAnimation<Color>(
        color ?? AppTheme.primary,
      ),
    ),
  );
}

class GrowthChip extends StatelessWidget {
  final num value;
  const GrowthChip({super.key, required this.value});

  @override
  Widget build(BuildContext context) {
    final positive = value >= 0;
    final color = positive ? const Color(0xFF1B7F5A) : const Color(0xFFC0392B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positive ? Icons.trending_up : Icons.trending_down,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            '${positive ? '+' : ''}${value.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class HorizontalBars extends StatelessWidget {
  final List<(String, num)> items;
  final Color? color;
  final String Function(num)? formatter;

  const HorizontalBars({
    super.key,
    required this.items,
    this.color,
    this.formatter,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text(
        'Belum ada data.',
        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
      );
    }
    final maxValue = items
        .map((e) => e.$2)
        .fold<num>(0, (a, b) => b > a ? b : a);
    final tint = color ?? AppTheme.primary;
    return Column(
      children: items.map((item) {
        final ratio = maxValue > 0 ? item.$2 / maxValue : 0.0;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    formatter != null ? formatter!(item.$2) : angka(item.$2),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              FarmerProgress(percent: ratio * 100, color: tint, height: 6),
            ],
          ),
        );
      }).toList(),
    );
  }
}

String compactRupiah(num value) {
  if (value >= 1000000000) {
    return 'Rp${(value / 1000000000).toStringAsFixed(1)} M';
  }
  if (value >= 1000000) {
    return 'Rp${(value / 1000000).toStringAsFixed(1)} jt';
  }
  if (value >= 1000) {
    return 'Rp${(value / 1000).toStringAsFixed(0)} rb';
  }
  return rupiah(value);
}
