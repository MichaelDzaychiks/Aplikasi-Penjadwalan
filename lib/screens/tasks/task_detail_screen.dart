import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/task_model.dart';
import '../../providers/pomodoro_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/statistics_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/common/priority_badge.dart';
import '../focus/pomodoro_screen.dart';
import 'task_form_screen.dart';

class TaskDetailScreen extends StatelessWidget {
  final int taskId;

  const TaskDetailScreen({super.key, required this.taskId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final taskProvider = context.watch<TaskProvider>();
    final settingsProvider = context.watch<SettingsProvider>();

    TaskModel? task;
    for (final item in taskProvider.allTasks) {
      if (item.id == taskId) {
        task = item;
        break;
      }
    }

    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Tugas')),
        body: const Center(child: Text('Tugas tidak ditemukan.')),
      );
    }

    final currentTask = task;
    final category = taskProvider.getCategoryById(currentTask.categoryId);
    final breakdown = currentTask.priorityBreakdown;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tugas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TaskFormScreen(existingTask: currentTask),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _confirmDelete(context, currentTask),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Row(
            children: [
              PriorityBadge(
                priority: currentTask.priority,
                isOverdue: currentTask.isOverdue,
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  currentTask.urgencyLabel,
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              if (category != null)
                Chip(
                  avatar: CircleAvatar(
                    backgroundColor: AppColors.fromHex(category.colorHex),
                    radius: 5,
                  ),
                  label: Text(category.name),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            currentTask.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              decoration:
                  currentTask.isCompleted ? TextDecoration.lineThrough : null,
            ),
          ),
          if (currentTask.description != null &&
              currentTask.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              currentTask.description!.trim(),
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          ],
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.calendar_today_rounded),
                  title: const Text('Tanggal Jadwal'),
                  subtitle: Text(DateFormatter.fullDate(currentTask.taskDate)),
                ),
                if (currentTask.startTime != null) ...[
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.access_time_rounded),
                    title: const Text('Waktu Pelaksanaan'),
                    subtitle: Text(
                      currentTask.endTime != null
                          ? '${currentTask.startTime} - ${currentTask.endTime}'
                          : currentTask.startTime!,
                    ),
                  ),
                ],
                const Divider(),
                ListTile(
                  leading: Icon(
                    Icons.event_available_rounded,
                    color: currentTask.isOverdue ? AppColors.overdue : null,
                  ),
                  title: const Text('Deadline'),
                  subtitle: Text(
                    currentTask.deadline != null
                        ? '${DateFormatter.dateTimeShort(currentTask.deadline!)} (${DateFormatter.relativeDeadline(currentTask.deadline!)})'
                        : 'Tidak ada deadline',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Pengingat'),
                  subtitle: Text(
                    currentTask.reminderEnabled &&
                            currentTask.reminderTime != null
                        ? DateFormatter.dateTimeShort(currentTask.reminderTime!)
                        : 'Tidak aktif',
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.repeat_rounded),
                  title: const Text('Pengulangan'),
                  subtitle: Text(
                    AppConstants.recurrenceLabel(currentTask.recurrenceType),
                  ),
                ),
              ],
            ),
          ),
          if (!currentTask.isCompleted) ...[
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Skor Prioritas Dinamis',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          breakdown.totalScore.toStringAsFixed(0),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _ScoreRow(
                      label: 'Bobot Prioritas Manual (Wp)',
                      value: '+${breakdown.priorityWeight}',
                    ),
                    _ScoreRow(
                      label: 'Bobot Kedekatan Deadline (Wd)',
                      value: '+${breakdown.deadlineWeight}',
                    ),
                    _ScoreRow(
                      label: 'Bonus Jadwal Hari Ini (Bt)',
                      value: '+${breakdown.todayBonus}',
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await taskProvider.toggleTaskCompletion(
                      currentTask,
                      notificationsAllowed:
                          settingsProvider.settings.notificationsEnabled,
                    );
                    if (context.mounted) {
                      await context.read<StatisticsProvider>().loadStatistics();
                    }
                  },
                  icon: Icon(
                    currentTask.isCompleted
                        ? Icons.replay_rounded
                        : Icons.check_circle_outline_rounded,
                  ),
                  label: Text(
                    currentTask.isCompleted
                        ? 'Batal Selesai'
                        : 'Tandai Selesai',
                  ),
                ),
              ),
              if (!currentTask.isCompleted) ...[
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    context.read<PomodoroProvider>().selectTask(currentTask);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PomodoroScreen()),
                    );
                  },
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Fokus'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, TaskModel task) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tugas?'),
        content: Text('Tugas "${task.title}" akan dihapus secara permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.overdue),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted && task.id != null) {
      await context.read<TaskProvider>().deleteTask(task.id!);
      if (context.mounted) {
        await context.read<StatisticsProvider>().loadStatistics();
        if (context.mounted) Navigator.pop(context);
      }
    }
  }
}

class _ScoreRow extends StatelessWidget {
  final String label;
  final String value;

  const _ScoreRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.75),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}