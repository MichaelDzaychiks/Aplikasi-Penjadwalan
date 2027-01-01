import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/date_formatter.dart';
import '../models/pomodoro_session_model.dart';
import '../models/task_completion_log_model.dart';
import '../models/task_model.dart';
import '../repositories/pomodoro_repository.dart';
import '../repositories/task_repository.dart';

class DailyStatPoint {
  final DateTime date;
  final String label;
  final int completedTasks;
  final int focusMinutes;

  const DailyStatPoint({
    required this.date,
    required this.label,
    required this.completedTasks,
    required this.focusMinutes,
  });
}

class StatisticsProvider extends ChangeNotifier {
  final TaskRepository _taskRepository = TaskRepository();
  final PomodoroRepository _pomodoroRepository = PomodoroRepository();

  int? _currentUserId;
  bool _isLoading = false;
  int _totalTasks = 0;
  int _completedTasks = 0;
  int _activeTasks = 0;
  int _overdueTasks = 0;

  int _completedToday = 0;
  int _completedThisWeek = 0;
  int _completedThisMonth = 0;

  int _totalPomodoroSessions = 0;
  int _totalFocusMinutes = 0;
  int _todayFocusMinutes = 0;

  List<DailyStatPoint> _last7Days = [];
  List<PomodoroSessionModel> _recentPomodoroSessions = [];

  int? get currentUserId => _currentUserId;
  bool get isLoading => _isLoading;
  int get totalTasks => _totalTasks;
  int get completedTasks => _completedTasks;
  int get activeTasks => _activeTasks;
  int get overdueTasks => _overdueTasks;

  int get completedToday => _completedToday;
  int get completedThisWeek => _completedThisWeek;
  int get completedThisMonth => _completedThisMonth;

  int get totalPomodoroSessions => _totalPomodoroSessions;
  int get totalFocusMinutes => _totalFocusMinutes;
  int get todayFocusMinutes => _todayFocusMinutes;

  List<DailyStatPoint> get last7Days => _last7Days;
  List<PomodoroSessionModel> get recentPomodoroSessions =>
      _recentPomodoroSessions;

  double get completionRate {
    if (_totalTasks == 0) return 0;
    return (_completedTasks / _totalTasks) * 100;
  }

  Future<void> loadForUser(int userId) async {
    _currentUserId = userId;
    await loadStatistics();
  }

  Future<void> loadStatistics() async {
    final userId = _currentUserId;
    if (userId == null) return;

    _isLoading = true;
    notifyListeners();

    final tasks = await _taskRepository.getAllTasks(userId);
    final logs = await _taskRepository.getAllCompletionLogs(userId);
    final sessions = await _pomodoroRepository.getAllSessions(userId);

    if (_currentUserId != userId) return;

    _computeTaskStats(tasks, logs);
    _computePomodoroStats(sessions);
    _computeLast7Days(logs, sessions);

    _isLoading = false;
    notifyListeners();
  }

  void clearState() {
    _currentUserId = null;
    _isLoading = false;
    _totalTasks = 0;
    _completedTasks = 0;
    _activeTasks = 0;
    _overdueTasks = 0;
    _completedToday = 0;
    _completedThisWeek = 0;
    _completedThisMonth = 0;
    _totalPomodoroSessions = 0;
    _totalFocusMinutes = 0;
    _todayFocusMinutes = 0;
    _last7Days = [];
    _recentPomodoroSessions = [];
    notifyListeners();
  }

  void _computeTaskStats(
    List<TaskModel> tasks,
    List<TaskCompletionLogModel> logs,
  ) {
    final now = DateTime.now();
    final todayStart = DateFormatter.dateOnly(now);
    final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    _totalTasks = tasks.length;
    _completedTasks = tasks.where((t) => t.isCompleted).length;
    _activeTasks = tasks.where((t) => !t.isCompleted).length;
    _overdueTasks = tasks.where((t) => t.isOverdue).length;

    _completedToday = logs
        .where((l) => DateFormatter.isSameDay(l.completedAt, now))
        .length;
    _completedThisWeek = logs
        .where((l) => !l.completedAt.isBefore(weekStart))
        .length;
    _completedThisMonth = logs
        .where((l) => !l.completedAt.isBefore(monthStart))
        .length;
  }

  void _computePomodoroStats(List<PomodoroSessionModel> sessions) {
    final now = DateTime.now();
    final focusSessions = sessions
        .where(
          (s) => s.sessionType == AppConstants.sessionFocus && s.isCompleted,
        )
        .toList();

    _totalPomodoroSessions = focusSessions.length;
    _totalFocusMinutes = focusSessions.fold<int>(
      0,
      (sum, item) => sum + item.durationMinutes,
    );
    _todayFocusMinutes = focusSessions
        .where((s) => DateFormatter.isSameDay(s.completedAt, now))
        .fold<int>(0, (sum, item) => sum + item.durationMinutes);
    _recentPomodoroSessions = focusSessions.take(10).toList();
  }

  void _computeLast7Days(
    List<TaskCompletionLogModel> logs,
    List<PomodoroSessionModel> sessions,
  ) {
    final today = DateFormatter.dateOnly(DateTime.now());
    final points = <DailyStatPoint>[];

    for (int i = 6; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final doneCount = logs
          .where((l) => DateFormatter.isSameDay(l.completedAt, day))
          .length;
      final focusMins = sessions
          .where((s) =>
              s.sessionType == AppConstants.sessionFocus &&
              s.isCompleted &&
              DateFormatter.isSameDay(s.completedAt, day))
          .fold<int>(0, (sum, item) => sum + item.durationMinutes);

      points.add(
        DailyStatPoint(
          date: day,
          label: DateFormatter.shortDayName(day.weekday),
          completedTasks: doneCount,
          focusMinutes: focusMins,
        ),
      );
    }

    _last7Days = points;
  }
}