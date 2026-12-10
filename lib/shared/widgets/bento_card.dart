import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Rounded bento-style container card supporting normal and emerald-accented states.
class BentoCard extends StatelessWidget {
  const BentoCard({
    super.key,
    required this.child,
    this.isHighlighted = false,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final bool isHighlighted;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final Color backgroundColor = isHighlighted
        ? AppTheme.emeraldAccent.withValues(alpha: isDark ? 0.14 : 0.10)
        : theme.colorScheme.surface;

    final Color borderColor = isHighlighted
        ? AppTheme.emeraldAccent.withValues(alpha: isDark ? 0.55 : 0.45)
        : theme.colorScheme.outline;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor,
          width: isHighlighted ? 1.4 : 1.0,
        ),
      ),
      child: child,
    );
  }
}
