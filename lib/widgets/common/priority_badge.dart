import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';

class PriorityBadge extends StatelessWidget {
  final int priority;
  final bool isOverdue;
  final bool compact;

  const PriorityBadge({
    super.key,
    required this.priority,
    this.isOverdue = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isOverdue ? AppColors.overdue : AppColors.priorityColor(priority);
    final label = isOverdue ? 'Terlambat' : AppConstants.priorityLabel(priority);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOverdue ? Icons.warning_amber_rounded : Icons.flag_rounded,
            size: compact ? 12 : 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}