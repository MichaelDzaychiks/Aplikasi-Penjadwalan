import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/task_model.dart';
import '../../providers/settings_provider.dart';
import '../../providers/statistics_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/calendar/day_timeline_view.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/task/task_card.dart';
import '../tasks/task_detail_screen.dart';
import '../tasks/task_form_screen.dart';

enum _CalendarViewMode { day, week, month }

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  _CalendarViewMode _viewMode = _CalendarViewMode.month;

  CalendarFormat get _tableFormat => _viewMode == _CalendarViewMode.week
      ? CalendarFormat.week
      : CalendarFormat.month;

  void _shiftDay(int deltaDays) {
    setState(() {
      _selectedDay = _selectedDay.add(Duration(days: deltaDays));
      _focusedDay = _selectedDay;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final taskProvider = context.watch<TaskProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final selectedTasks = taskProvider.getTasksForDate(_selectedDay);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender'),
        actions: [
          TextButton(
            onPressed: () {
              final now = DateTime.now();
              setState(() {
                _selectedDay = now;
                _focusedDay = now;
              });
            },
            child: const Text('Hari Ini'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'calendar_add_fab',
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TaskFormScreen(initialDate: _selectedDay),
            ),
          );
          if (context.mounted) {
            context.read<StatisticsProvider>().loadStatistics();
          }
        },
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: SegmentedButton<_CalendarViewMode>(
              segments: const [
                ButtonSegment(
                  value: _CalendarViewMode.day,
                  label: Text('Hari'),
                  icon: Icon(Icons.view_day_outlined, size: 16),
                ),
                ButtonSegment(
                  value: _CalendarViewMode.week,
                  label: Text('Minggu'),
                  icon: Icon(Icons.view_week_outlined, size: 16),
                ),
                ButtonSegment(
                  value: _CalendarViewMode.month,
                  label: Text('Bulan'),
                  icon: Icon(Icons.calendar_view_month_outlined, size: 16),
                ),
              ],
              selected: {_viewMode},
              onSelectionChanged: (selection) {
                setState(() => _viewMode = selection.first);
              },
            ),
          ),
          if (_viewMode == _CalendarViewMode.day) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Card(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => _shiftDay(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      DateFormatter.fullDate(_selectedDay),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _shiftDay(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: DayTimelineView(
                selectedDate: _selectedDay,
                tasks: selectedTasks,
                categoryLookup: taskProvider.getCategoryById,
                onTaskTap: (task) => _openDetail(context, task),
                onToggleComplete: (task) async {
                  await taskProvider.toggleTaskCompletion(
                    task,
                    notificationsAllowed:
                        settingsProvider.settings.notificationsEnabled,
                  );
                  if (context.mounted) {
                    context.read<StatisticsProvider>().loadStatistics();
                  }
                },
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TableCalendar<TaskModel>(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2035, 12, 31),
                    focusedDay: _focusedDay,
                    calendarFormat: _tableFormat,
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    selectedDayPredicate: (day) =>
                        DateFormatter.isSameDay(day, _selectedDay),
                    eventLoader: (day) => taskProvider.getTasksForDate(day),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                    },
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextFormatter: (date, _) =>
                          DateFormatter.monthYear(date),
                      titleTextStyle: theme.textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    calendarStyle: CalendarStyle(
                      todayDecoration: BoxDecoration(
                        color:
                            theme.colorScheme.primary.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                      ),
                      todayTextStyle: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                      selectedDecoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      markerDecoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      markersMaxCount: 3,
                    ),
                    calendarBuilders: CalendarBuilders(
                      markerBuilder: (context, date, events) {
                        if (events.isEmpty) return null;
                        return Positioned(
                          bottom: 4,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: events.take(3).map((task) {
                              final color = task.isCompleted
                                  ? AppColors.success
                                  : AppColors.priorityColor(task.priority);
                              return Container(
                                width: 6,
                                height: 6,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormatter.fullDate(_selectedDay),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${selectedTasks.length} tugas',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: selectedTasks.isEmpty
                  ? EmptyStateWidget(
                      icon: Icons.event_note_outlined,
                      title: 'Tidak ada jadwal',
                      subtitle:
                          'Belum ada tugas pada tanggal ini. Tekan tombol + untuk menambahkan.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 88),
                      itemCount: selectedTasks.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final task = selectedTasks[index];
                        return TaskCard(
                          task: task,
                          category:
                              taskProvider.getCategoryById(task.categoryId),
                          onTap: () => _openDetail(context, task),
                          onToggleComplete: () async {
                            await taskProvider.toggleTaskCompletion(
                              task,
                              notificationsAllowed: settingsProvider
                                  .settings.notificationsEnabled,
                            );
                            if (context.mounted) {
                              context
                                  .read<StatisticsProvider>()
                                  .loadStatistics();
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ],
      ),
    );
  }

  void _openDetail(BuildContext context, TaskModel task) {
    if (task.id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: task.id!)),
    );
  }
}