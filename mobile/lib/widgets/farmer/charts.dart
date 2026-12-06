import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class SimpleLineChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final double height;
  final Color? color;
  final bool showArea;

  const SimpleLineChart({
    super.key,
    required this.values,
    this.labels = const [],
    this.height = 150,
    this.color,
    this.showArea = true,
  });

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text(
            'Belum ada data penjualan',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ),
      );
    }
    final tint = color ?? AppTheme.primary;
    final step = labels.length > 6 ? (labels.length / 6).ceil() : 1;
    final visible = <(int, String)>[];
    for (var i = 0; i < labels.length; i += step) {
      visible.add((i, labels[i]));
    }
    return Column(
      children: [
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _LinePainter(
              values: values,
              color: tint,
              showArea: showArea,
            ),
          ),
        ),
        if (labels.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: visible
                .map(
                  (entry) => Expanded(
                    child: Text(
                      entry.$2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final bool showArea;

  _LinePainter({
    required this.values,
    required this.color,
    required this.showArea,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppTheme.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (values.isEmpty) return;
    final maxValue = values.fold<double>(0, (a, b) => math.max(a, b));
    final minValue = values.fold<double>(values.first, (a, b) => math.min(a, b));
    final span = math.max(maxValue - minValue, 1);
    const padY = 8.0;
    final usableHeight = size.height - padY * 2;
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * i / (values.length - 1);
      final normalized = (values[i] - minValue) / span;
      final y = padY + usableHeight * (1 - normalized);
      points.add(Offset(x, y));
    }

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      line.lineTo(points[i].dx, points[i].dy);
    }

    if (showArea) {
      final area = Path.from(line)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();
      final gradient = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size);
      canvas.drawPath(area, gradient);
    }

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(line, linePaint);

    final dotPaint = Paint()..color = color;
    for (final point in points) {
      canvas.drawCircle(point, 2.6, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

class SimpleBarChart extends StatelessWidget {
  final List<(String, num)> items;
  final double height;
  final Color? color;

  const SimpleBarChart({
    super.key,
    required this.items,
    this.height = 140,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text(
            'Belum ada data',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
        ),
      );
    }
    final maxValue = items
        .map((e) => e.$2)
        .fold<num>(0, (a, b) => b > a ? b : a);
    final tint = color ?? AppTheme.primary;
    return Column(
      children: [
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: items.map((item) {
              final ratio = maxValue > 0 ? item.$2 / maxValue : 0.0;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${item.$2}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          height: (height - 34) * ratio + 4,
                          decoration: BoxDecoration(
                            color: tint.withValues(
                              alpha: 0.35 + ratio * 0.65,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: items
              .map(
                (item) => Expanded(
                  child: Text(
                    item.$1,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
