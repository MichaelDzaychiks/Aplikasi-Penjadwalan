import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/task_model.dart';
import '../../providers/settings_provider.dart';
import '../../providers/statistics_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/task/task_card.dart';
import '../notes/notes_screen.dart';
import '../statistics/statistics_screen.dart';
import '../tasks/all_tasks_screen.dart';
import '../tasks/task_detail_screen.dart';
import '../tasks/task_form_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const HomeScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingsProvider = context.watch<SettingsProvider>();
    final taskProvider = context.watch<TaskProvider>();

    final profile = settingsProvider.profile;
    final todayTasks = taskProvider.todayTasks;
    final activeCount = taskProvider.todayActiveTasks.length;
    final completedCount = taskProvider.todayCompletedTasks.length;
    final totalToday = todayTasks.length;
    final progress = totalToday == 0 ? 0.0 : completedCount / totalToday;
    final upcomingTasks = taskProvider.upcomingDeadlineTasks;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await taskProvider.loadAll();
            if (context.mounted) {
              await context.read<StatisticsProvider>().loadStatistics();
            }
          },
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormatter.fullDate(DateTime.now()),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${DateFormatter.greetingByTime()}, ${profile.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => onNavigateTab(4),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor:
                              theme.colorScheme.primary.withValues(alpha: 0.14),
                          backgroundImage: profile.avatarPath != null &&
                                  File(profile.avatarPath!).existsSync()
                              ? FileImage(File(profile.avatarPath!))
                              : null,
                          child: profile.avatarPath == null ||
                                  !File(profile.avatarPath!).existsSync()
                              ? Text(
                                  profile.name.isNotEmpty
                                      ? profile.name[0].toUpperCase()
                                      : 'P',
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: _ProgressHeroCard(
                    totalToday: totalToday,
                    completedCount: completedCount,
                    activeCount: activeCount,
                    progress: progress,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: _QuickAccessButton(
                          icon: Icons.sticky_note_2_outlined,
                          label: 'Notes',
                          color: const Color(0xFFF59E0B),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NotesScreen(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickAccessButton(
                          icon: Icons.calendar_month_outlined,
                          label: 'Kalender',
                          color: const Color(0xFF0EA5E9),
                          onTap: () => onNavigateTab(1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickAccessButton(
                          icon: Icons.timer_outlined,
                          label: 'Pomodoro',
                          color: const Color(0xFFEF4444),
                          onTap: () => onNavigateTab(3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickAccessButton(
                          icon: Icons.bar_chart_rounded,
                          label: 'Statistik',
                          color: const Color(0xFF10B981),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const StatisticsScreen(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (upcomingTasks.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'Mendekati Deadline',
                      actionLabel: 'Semua',
                      onAction: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AllTasksScreen(),
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 112,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      itemCount:
                          upcomingTasks.length > 5 ? 5 : upcomingTasks.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final task = upcomingTasks[index];
                        return _UpcomingDeadlineCard(
                          task: task,
                          onTap: () => _openTaskDetail(context, task),
                        );
                      },
                    ),
                  ),
                ),
              ],
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Prioritas Hari Ini',
                    actionLabel: 'Lihat Semua',
                    onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AllTasksScreen()),
                    ),
                  ),
                ),
              ),
              if (todayTasks.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyStateWidget(
                    icon: Icons.task_alt_rounded,
                    title: 'Belum ada jadwal hari ini',
                    subtitle:
                        'Mulai catat tugas harianmu dan biarkan sistem menyusun urutan prioritas terbaik.',
                    actionLabel: 'Tambah Tugas',
                    onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TaskFormScreen()),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  sliver: SliverList.separated(
                    itemCount: todayTasks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final task = todayTasks[index];
                      return TaskCard(
                        task: task,
                        category: taskProvider.getCategoryById(task.categoryId),
                        onTap: () => _openTaskDetail(context, task),
                        onToggleComplete: () async {
                          await taskProvider.toggleTaskCompletion(
                            task,
                            notificationsAllowed:
                                settingsProvider.settings.notificationsEnabled,
                          );
                          if (context.mounted) {
                            context.read<StatisticsProvider>().loadStatistics();
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openTaskDetail(BuildContext context, TaskModel task) {
    if (task.id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: task.id!)),
    );
  }
}

class _ProgressHeroCard extends StatelessWidget {
  final int totalToday;
  final int completedCount;
  final int activeCount;
  final double progress;

  const _ProgressHeroCard({
    required this.totalToday,
    required this.completedCount,
    required this.activeCount,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final percent = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primary, primary.withValues(alpha: 0.78)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Progres Hari Ini',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$percent%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.24),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _HeroStatItem(label: 'Total', value: '$totalToday'),
              _HeroStatItem(label: 'Selesai', value: '$completedCount'),
              _HeroStatItem(label: 'Tersisa', value: '$activeCount'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStatItem extends StatelessWidget {
  final String label;
  final String value;

  const _HeroStatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAccessButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAccessButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingDeadlineCard extends StatelessWidget {
  final TaskModel task;
  final VoidCallback onTap;

  const _UpcomingDeadlineCard({required this.task, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = task.isOverdue
        ? AppColors.overdue
        : AppColors.priorityColor(task.priority);

    return SizedBox(
      width: 200,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        task.urgencyLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 13, color: color),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        task.deadline != null
                            ? DateFormatter.relativeDeadline(task.deadline!)
                            : DateFormatter.shortDate(task.taskDate),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}