import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/pomodoro_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/pomodoro/circular_timer_widget.dart';

class PomodoroScreen extends StatelessWidget {
  const PomodoroScreen({super.key});

  Color _sessionColor(BuildContext context, String type) {
    switch (type) {
      case AppConstants.sessionShortBreak:
        return AppColors.success;
      case AppConstants.sessionLongBreak:
        return AppColors.info;
      case AppConstants.sessionFocus:
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pomodoro = context.watch<PomodoroProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final activeColor = _sessionColor(context, pomodoro.currentSessionType);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomodoro Fokus'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showDurationDialog(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: AppConstants.sessionFocus,
                label: Text('Fokus'),
              ),
              ButtonSegment(
                value: AppConstants.sessionShortBreak,
                label: Text('Pendek'),
              ),
              ButtonSegment(
                value: AppConstants.sessionLongBreak,
                label: Text('Panjang'),
              ),
            ],
            selected: {pomodoro.currentSessionType},
            onSelectionChanged: (selection) {
              pomodoro.switchSessionType(selection.first);
            },
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: Icon(Icons.task_alt_rounded, color: activeColor),
              title: Text(
                pomodoro.activeTask?.title ?? 'Pilih Tugas yang Dikerjakan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                pomodoro.activeTask != null
                    ? 'Terhubung ke sesi fokus saat ini'
                    : 'Opsional — ketuk untuk memilih tugas aktif',
              ),
              trailing: pomodoro.activeTask != null
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => pomodoro.selectTask(null),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: () => _showTaskPicker(context),
            ),
          ),
          const SizedBox(height: 28),
          Center(
            child: CircularTimerWidget(
              progress: pomodoro.progress,
              remainingSeconds: pomodoro.remainingSeconds,
              sessionLabel: pomodoro.sessionLabel,
              activeColor: activeColor,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(pomodoro.sessionsBeforeLongBreak, (index) {
              final filled = index <
                  (pomodoro.completedFocusCount %
                      pomodoro.sessionsBeforeLongBreak);
              return Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: filled ? activeColor : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: activeColor, width: 2),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Siklus ${pomodoro.completedFocusCount % pomodoro.sessionsBeforeLongBreak}/${pomodoro.sessionsBeforeLongBreak} menuju istirahat panjang',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
              ),
            ),
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => pomodoro.reset(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reset'),
              ),
              const SizedBox(width: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: activeColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                ),
                onPressed: () {
                  if (pomodoro.isRunning) {
                    pomodoro.pause();
                  } else {
                    pomodoro.start(
                      notificationsAllowed:
                          settingsProvider.settings.notificationsEnabled,
                    );
                  }
                },
                icon: Icon(
                  pomodoro.isRunning
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
                label: Text(
                  pomodoro.isRunning
                      ? 'Jeda'
                      : (pomodoro.remainingSeconds < pomodoro.totalSeconds
                          ? 'Lanjutkan'
                          : 'Mulai'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: _PomodoroStatTile(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Sesi Hari Ini',
                  value: '${pomodoro.todayCompletedFocusCount} sesi',
                  color: activeColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PomodoroStatTile(
                  icon: Icons.hourglass_bottom_rounded,
                  label: 'Total Fokus',
                  value: '${pomodoro.todayFocusMinutes} menit',
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showTaskPicker(BuildContext context) {
    final activeTasks = context
        .read<TaskProvider>()
        .allTasks
        .where((t) => !t.isCompleted)
        .toList();

    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Pilih Tugas Aktif',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            if (activeTasks.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Text('Tidak ada tugas aktif saat ini.'),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: activeTasks.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (_, index) {
                    final task = activeTasks[index];
                    return ListTile(
                      leading: Icon(
                        Icons.flag_rounded,
                        color: AppColors.priorityColor(task.priority),
                      ),
                      title: Text(task.title),
                      subtitle: Text(task.urgencyLabel),
                      onTap: () {
                        context.read<PomodoroProvider>().selectTask(task);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showDurationDialog(BuildContext context) {
    final settings = context.read<SettingsProvider>().settings;
    int focus = settings.focusMinutes;
    int shortBreak = settings.shortBreakMinutes;
    int longBreak = settings.longBreakMinutes;
    int cycles = settings.sessionsBeforeLongBreak;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Pengaturan Durasi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DurationStepper(
                label: 'Fokus (menit)',
                value: focus,
                min: 1,
                max: 90,
                onChanged: (v) => setState(() => focus = v),
              ),
              _DurationStepper(
                label: 'Istirahat Pendek',
                value: shortBreak,
                min: 1,
                max: 30,
                onChanged: (v) => setState(() => shortBreak = v),
              ),
              _DurationStepper(
                label: 'Istirahat Panjang',
                value: longBreak,
                min: 5,
                max: 60,
                onChanged: (v) => setState(() => longBreak = v),
              ),
              _DurationStepper(
                label: 'Sesi / Siklus',
                value: cycles,
                min: 2,
                max: 8,
                onChanged: (v) => setState(() => cycles = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final settingsProv = context.read<SettingsProvider>();
                final pomodoroProv = context.read<PomodoroProvider>();
                await settingsProv.updatePomodoroDurations(
                  focusMinutes: focus,
                  shortBreakMinutes: shortBreak,
                  longBreakMinutes: longBreak,
                  sessionsBeforeLongBreak: cycles,
                );
                pomodoroProv.syncFromSettings(settingsProv.settings);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PomodoroStatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _PomodoroStatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.textTheme.bodySmall?.color
                          ?.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DurationStepper extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const _DurationStepper({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}