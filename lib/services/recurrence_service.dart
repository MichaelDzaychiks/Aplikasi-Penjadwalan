import '../core/constants/app_constants.dart';
import '../models/task_model.dart';

class RecurrenceService {
  RecurrenceService._();

  static DateTime? computeNextDate({
    required DateTime currentDate,
    required String recurrenceType,
    int interval = 1,
    List<int> recurrenceDays = const [],
  }) {
    final safeInterval = interval < 1 ? 1 : interval;

    switch (recurrenceType) {
      case AppConstants.recurrenceDaily:
        return currentDate.add(Duration(days: safeInterval));

      case AppConstants.recurrenceWeekly:
        return currentDate.add(Duration(days: 7 * safeInterval));

      case AppConstants.recurrenceMonthly:
        return _addMonths(currentDate, safeInterval);

      case AppConstants.recurrenceCustomDays:
        if (recurrenceDays.isEmpty) {
          return currentDate.add(Duration(days: safeInterval));
        }
        final sortedDays = [...recurrenceDays]..sort();
        for (int offset = 1; offset <= 7; offset++) {
          final candidate = currentDate.add(Duration(days: offset));
          if (sortedDays.contains(candidate.weekday)) {
            return candidate;
          }
        }
        return currentDate.add(const Duration(days: 7));

      case AppConstants.recurrenceNone:
      default:
        return null;
    }
  }

  static TaskModel? generateNextOccurrence(TaskModel task) {
    if (!task.isRecurring) return null;

    final nextTaskDate = computeNextDate(
      currentDate: task.taskDate,
      recurrenceType: task.recurrenceType,
      interval: task.recurrenceInterval,
      recurrenceDays: task.recurrenceDays,
    );
    if (nextTaskDate == null) return null;

    final dayShift = nextTaskDate.difference(task.taskDate);
    final nextDeadline = task.deadline?.add(dayShift);
    final nextReminder = task.reminderTime?.add(dayShift);
    final now = DateTime.now();

    return task.copyWith(
      taskDate: nextTaskDate,
      deadline: nextDeadline,
      reminderTime: nextReminder,
      isCompleted: false,
      clearCompletedAt: true,
      updatedAt: now,
    );
  }

  static DateTime _addMonths(DateTime date, int monthsToAdd) {
    final totalMonths = (date.year * 12 + date.month - 1) + monthsToAdd;
    final newYear = totalMonths ~/ 12;
    final newMonth = (totalMonths % 12) + 1;
    final lastDayOfTargetMonth = DateTime(newYear, newMonth + 1, 0).day;
    final clampedDay =
        date.day > lastDayOfTargetMonth ? lastDayOfTargetMonth : date.day;

    return DateTime(
      newYear,
      newMonth,
      clampedDay,
      date.hour,
      date.minute,
      date.second,
    );
  }
}