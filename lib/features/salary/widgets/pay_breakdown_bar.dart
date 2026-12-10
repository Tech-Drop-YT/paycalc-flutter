import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/number_formatter.dart';

/// Lightweight visual ratio bar built with pure Flutter [CustomPaint].
class PayBreakdownBar extends StatelessWidget {
  const PayBreakdownBar({
    super.key,
    required this.netRatio,
    required this.netAnnual,
    required this.deductionsAnnual,
    required this.taxPercent,
  });

  final double netRatio;
  final double netAnnual;
  final double deductionsAnnual;
  final double taxPercent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final clampedNetRatio = netRatio.clamp(0.0, 1.0);
    final netPct = (100.0 - taxPercent).clamp(0.0, 100.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Take-Home vs. Deductions',
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${NumberFormatter.formatCompact(netPct)}% Net',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: clampedNetRatio),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, animatedRatio, _) {
            return SizedBox(
              width: double.infinity,
              height: 18,
              child: CustomPaint(
                painter: _BreakdownBarPainter(
                  netRatio: animatedRatio,
                  netColor: AppTheme.emeraldAccent,
                  deductionColor: AppTheme.deductionCoral,
                  trackColor: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFE2E8F0),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _LegendItem(
              color: AppTheme.emeraldAccent,
              label: 'Net Pay (${NumberFormatter.formatCompact(netPct)}%)',
              value: '${NumberFormatter.formatCurrency(netAnnual)}/yr',
            ),
            _LegendItem(
              color: AppTheme.deductionCoral,
              label:
                  'Deductions (${NumberFormatter.formatCompact(taxPercent)}%)',
              value: '${NumberFormatter.formatCurrency(deductionsAnnual)}/yr',
            ),
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _BreakdownBarPainter extends CustomPainter {
  const _BreakdownBarPainter({
    required this.netRatio,
    required this.netColor,
    required this.deductionColor,
    required this.trackColor,
  });

  final double netRatio;
  final Color netColor;
  final Color deductionColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final radius = Radius.circular(size.height / 2);

    // Background track.
    final trackPaint = Paint()..color = trackColor;
    canvas.drawRRect(RRect.fromRectAndRadius(fullRect, radius), trackPaint);

    // Clip segments inside rounded pill.
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(fullRect, radius));

    final clamped = netRatio.clamp(0.0, 1.0);
    final gap = (clamped > 0.01 && clamped < 0.99) ? 3.0 : 0.0;
    final netWidth = (size.width * clamped - gap / 2).clamp(0.0, size.width);

    if (netWidth > 0) {
      final netPaint = Paint()..color = netColor;
      canvas.drawRect(Rect.fromLTWH(0, 0, netWidth, size.height), netPaint);
    }

    final deductionStart = (netWidth + gap).clamp(0.0, size.width);
    final deductionWidth = (size.width - deductionStart).clamp(0.0, size.width);
    if (deductionWidth > 0) {
      final deductionPaint = Paint()..color = deductionColor;
      canvas.drawRect(
        Rect.fromLTWH(deductionStart, 0, deductionWidth, size.height),
        deductionPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BreakdownBarPainter oldDelegate) {
    return oldDelegate.netRatio != netRatio ||
        oldDelegate.netColor != netColor ||
        oldDelegate.deductionColor != deductionColor ||
        oldDelegate.trackColor != trackColor;
  }
}
