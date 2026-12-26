import '../constants/app_constants.dart';
import 'date_formatter.dart';

class PriorityScoreBreakdown {
  final int priorityWeight;
  final int deadlineWeight;
  final int todayBonus;
  final double totalScore;
  final bool isOverdue;

  const PriorityScoreBreakdown({
    required this.priorityWeight,
    required this.deadlineWeight,
    required this.todayBonus,
    required this.totalScore,
    required this.isOverdue,
  });
}

class PriorityCalculator {
  PriorityCalculator._();

  static const int weightHigh = 60;
  static const int weightMedium = 35;
  static const int weightLow = 15;

  static const int weightOverdue = 50;
  static const int weightWithin2Hours = 45;
  static const int weightWithin6Hours = 38;
  static const int weightWithin24Hours = 30;
  static const int weightWithin3Days = 20;
  static const int weightWithin7Days = 10;
  static const int weightBeyond7Days = 5;
  static const int weightNoDeadline = 0;

  static const int bonusToday = 8;

  static int getManualPriorityWeight(int priority) {
    switch (priority) {
      case AppConstants.priorityHigh:
        return weightHigh;
      case AppConstants.priorityMedium:
        return weightMedium;
      case AppConstants.priorityLow:
      default:
        return weightLow;
    }
  }

  static int getDeadlineWeight(DateTime? deadline, {DateTime? referenceTime}) {
    if (deadline == null) return weightNoDeadline;
    final now = referenceTime ?? DateTime.now();
    final diff = deadline.difference(now);

    if (diff.isNegative) return weightOverdue;
    if (diff.inMinutes <= 120) return weightWithin2Hours;
    if (diff.inMinutes <= 360) return weightWithin6Hours;
    if (diff.inHours <= 24) return weightWithin24Hours;
    if (diff.inDays <= 3) return weightWithin3Days;
    if (diff.inDays <= 7) return weightWithin7Days;
    return weightBeyond7Days;
  }

  static bool isOverdue({
    required DateTime? deadline,
    required bool isCompleted,
    DateTime? referenceTime,
  }) {
    if (isCompleted || deadline == null) return false;
    final now = referenceTime ?? DateTime.now();
    return deadline.isBefore(now);
  }

  static PriorityScoreBreakdown calculateBreakdown({
    required int priority,
    required DateTime? deadline,
    required DateTime taskDate,
    required bool isCompleted,
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();
    if (isCompleted) {
      return const PriorityScoreBreakdown(
        priorityWeight: 0,
        deadlineWeight: 0,
        todayBonus: 0,
        totalScore: -1,
        isOverdue: false,
      );
    }

    final wp = getManualPriorityWeight(priority);
    final wd = getDeadlineWeight(deadline, referenceTime: now);
    final bt = DateFormatter.isSameDay(taskDate, now) ? bonusToday : 0;
    final overdue = isOverdue(
      deadline: deadline,
      isCompleted: isCompleted,
      referenceTime: now,
    );

    return PriorityScoreBreakdown(
      priorityWeight: wp,
      deadlineWeight: wd,
      todayBonus: bt,
      totalScore: (wp + wd + bt).toDouble(),
      isOverdue: overdue,
    );
  }

  static double calculateScore({
    required int priority,
    required DateTime? deadline,
    required DateTime taskDate,
    required bool isCompleted,
    DateTime? referenceTime,
  }) {
    return calculateBreakdown(
      priority: priority,
      deadline: deadline,
      taskDate: taskDate,
      isCompleted: isCompleted,
      referenceTime: referenceTime,
    ).totalScore;
  }

  static String urgencyLabel({
    required int priority,
    required DateTime? deadline,
    required DateTime taskDate,
    required bool isCompleted,
    DateTime? referenceTime,
  }) {
    if (isCompleted) return 'Selesai';
    final breakdown = calculateBreakdown(
      priority: priority,
      deadline: deadline,
      taskDate: taskDate,
      isCompleted: isCompleted,
      referenceTime: referenceTime,
    );
    if (breakdown.isOverdue) return 'Terlambat';
    if (breakdown.totalScore >= 90) return 'Sangat Mendesak';
    if (breakdown.totalScore >= 65) return 'Mendesak';
    if (breakdown.totalScore >= 40) return 'Normal';
    return 'Santai';
  }

  static int compareActiveTasks({
    required double scoreA,
    required double scoreB,
    required DateTime? deadlineA,
    required DateTime? deadlineB,
    required int priorityA,
    required int priorityB,
    required DateTime createdAtA,
    required DateTime createdAtB,
  }) {
    final scoreCompare = scoreB.compareTo(scoreA);
    if (scoreCompare != 0) return scoreCompare;

    if (deadlineA != null && deadlineB != null) {
      final deadlineCompare = deadlineA.compareTo(deadlineB);
      if (deadlineCompare != 0) return deadlineCompare;
    } else if (deadlineA != null) {
      return -1;
    } else if (deadlineB != null) {
      return 1;
    }

    final priorityCompare = priorityB.compareTo(priorityA);
    if (priorityCompare != 0) return priorityCompare;

    return createdAtA.compareTo(createdAtB);
  }
}