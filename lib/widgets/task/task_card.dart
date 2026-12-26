import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/category_model.dart';
import '../../models/task_model.dart';
import '../common/priority_badge.dart';

class TaskCard extends StatelessWidget {
  final TaskModel task;
  final CategoryModel? category;
  final VoidCallback onToggleComplete;
  final VoidCallback onTap;

  const TaskCard({
    super.key,
    required this.task,
    this.category,
    required this.onToggleComplete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final priorityColor = AppColors.priorityColor(task.priority);
    final isDone = task.isCompleted;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: isDone
                    ? theme.dividerColor
                    : (task.isOverdue ? AppColors.overdue : priorityColor),
                width: 4,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onToggleComplete,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(
                    isDone
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: isDone ? AppColors.success : priorityColor,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              decoration:
                                  isDone ? TextDecoration.lineThrough : null,
                              color: isDone
                                  ? theme.textTheme.bodyMedium?.color
                                      ?.withValues(alpha: 0.5)
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PriorityBadge(
                          priority: task.priority,
                          isOverdue: task.isOverdue,
                          compact: true,
                        ),
                      ],
                    ),
                    if (task.description != null &&
                        task.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.description!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color
                              ?.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (task.deadline != null)
                          _MetaChip(
                            icon: Icons.schedule_rounded,
                            label: DateFormatter.relativeDeadline(task.deadline!),
                            color: task.isOverdue
                                ? AppColors.overdue
                                : theme.colorScheme.primary,
                          )
                        else
                          _MetaChip(
                            icon: Icons.calendar_today_rounded,
                            label: DateFormatter.dayAndShortDate(task.taskDate),
                            color: theme.textTheme.bodySmall?.color
                                    ?.withValues(alpha: 0.75) ??
                                Colors.grey,
                          ),
                        if (task.startTime != null && task.startTime!.isNotEmpty)
                          _MetaChip(
                            icon: Icons.access_time_rounded,
                            label: task.endTime != null &&
                                    task.endTime!.isNotEmpty
                                ? '${task.startTime} - ${task.endTime}'
                                : task.startTime!,
                            color: theme.textTheme.bodySmall?.color
                                    ?.withValues(alpha: 0.75) ??
                                Colors.grey,
                          ),
                        if (category != null)
                          _MetaChip(
                            icon: Icons.label_outline_rounded,
                            label: category!.name,
                            color: AppColors.fromHex(category!.colorHex),
                          ),
                        if (task.isRecurring)
                          Icon(
                            Icons.repeat_rounded,
                            size: 14,
                            color: theme.colorScheme.primary,
                          ),
                        if (task.reminderEnabled && !isDone)
                          Icon(
                            Icons.notifications_active_outlined,
                            size: 14,
                            color: theme.colorScheme.primary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}