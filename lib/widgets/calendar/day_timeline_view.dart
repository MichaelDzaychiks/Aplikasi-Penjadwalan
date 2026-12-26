import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/category_model.dart';
import '../../models/task_model.dart';

class DayTimelineView extends StatelessWidget {
  final DateTime selectedDate;
  final List<TaskModel> tasks;
  final CategoryModel? Function(int?) categoryLookup;
  final ValueChanged<TaskModel> onTaskTap;
  final ValueChanged<TaskModel> onToggleComplete;

  const DayTimelineView({
    super.key,
    required this.selectedDate,
    required this.tasks,
    required this.categoryLookup,
    required this.onTaskTap,
    required this.onToggleComplete,
  });

  int? _extractHour(TaskModel task) {
    if (task.startTime != null && task.startTime!.contains(':')) {
      final parts = task.startTime!.split(':');
      return int.tryParse(parts.first);
    }
    if (task.deadline != null) {
      return task.deadline!.hour;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allDayTasks = tasks.where((t) => _extractHour(t) == null).toList();
    final Map<int, List<TaskModel>> hourlyTasks = {};
    for (final task in tasks) {
      final hour = _extractHour(task);
      if (hour != null) {
        hourlyTasks.putIfAbsent(hour, () => []).add(task);
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        if (allDayTasks.isNotEmpty) ...[
          Text(
            'Sepanjang Hari',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          for (final task in allDayTasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _TimelineTaskTile(
                task: task,
                category: categoryLookup(task.categoryId),
                onTap: () => onTaskTap(task),
                onToggle: () => onToggleComplete(task),
              ),
            ),
          const Divider(height: 24),
        ],
        for (int hour = 5; hour <= 23; hour++)
          _buildHourSlot(context, hour, hourlyTasks[hour] ?? const []),
      ],
    );
  }

  Widget _buildHourSlot(
    BuildContext context,
    int hour,
    List<TaskModel> slotTasks,
  ) {
    final theme = Theme.of(context);
    final hourLabel = '${hour.toString().padLeft(2, '0')}:00';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                hourLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.65),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: theme.dividerColor, width: 0.8),
                ),
              ),
              padding: const EdgeInsets.only(left: 10, top: 6, bottom: 8),
              child: slotTasks.isEmpty
                  ? const SizedBox.shrink()
                  : Column(
                      children: slotTasks
                          .map(
                            (task) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: _TimelineTaskTile(
                                task: task,
                                category: categoryLookup(task.categoryId),
                                onTap: () => onTaskTap(task),
                                onToggle: () => onToggleComplete(task),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineTaskTile extends StatelessWidget {
  final TaskModel task;
  final CategoryModel? category;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  const _TimelineTaskTile({
    required this.task,
    this.category,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = category != null
        ? AppColors.fromHex(category!.colorHex)
        : AppColors.priorityColor(task.priority);

    return Material(
      color: accent.withValues(alpha: task.isCompleted ? 0.08 : 0.14),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border(
              left: BorderSide(color: accent, width: 3.5),
            ),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: onToggle,
                child: Icon(
                  task.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: task.isCompleted ? AppColors.success : accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (task.startTime != null)
                      Text(
                        task.endTime != null
                            ? '${task.startTime} - ${task.endTime}'
                            : task.startTime!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color
                              ?.withValues(alpha: 0.75),
                        ),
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