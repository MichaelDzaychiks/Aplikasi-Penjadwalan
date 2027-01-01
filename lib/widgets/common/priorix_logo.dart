import 'package:flutter/material.dart';

class PriorixLogo extends StatelessWidget {
  final double size;
  final bool showBorder;

  const PriorixLogo({
    super.key,
    this.size = 72,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = size * 0.28;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(radius),
        border: showBorder
            ? Border.all(
                color: colorScheme.primary.withValues(alpha: 0.24),
                width: 1.5,
              )
            : null,
      ),
      child: Center(
        child: Container(
          width: size * 0.68,
          height: size * 0.68,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(radius * 0.72),
          ),
          child: Icon(
            Icons.task_alt_rounded,
            size: size * 0.4,
            color: colorScheme.onPrimary,
          ),
        ),
      ),
    );
  }
}