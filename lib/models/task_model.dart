import '../core/constants/app_constants.dart';
import '../core/constants/db_constants.dart';
import '../core/utils/priority_calculator.dart';

class TaskModel {
  final int? id;
  final int? userId;
  final String title;
  final String? description;
  final DateTime taskDate;
  final String? startTime;
  final String? endTime;
  final DateTime? deadline;
  final int priority;
  final int? categoryId;
  final bool isCompleted;
  final DateTime? completedAt;
  final bool reminderEnabled;
  final int reminderOffsetMinutes;
  final DateTime? reminderTime;
  final String recurrenceType;
  final int recurrenceInterval;
  final List<int> recurrenceDays;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TaskModel({
    this.id,
    this.userId,
    required this.title,
    this.description,
    required this.taskDate,
    this.startTime,
    this.endTime,
    this.deadline,
    this.priority = AppConstants.priorityMedium,
    this.categoryId,
    this.isCompleted = false,
    this.completedAt,
    this.reminderEnabled = false,
    this.reminderOffsetMinutes = 0,
    this.reminderTime,
    this.recurrenceType = AppConstants.recurrenceNone,
    this.recurrenceInterval = 1,
    this.recurrenceDays = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isRecurring => recurrenceType != AppConstants.recurrenceNone;

  bool get isOverdue => PriorityCalculator.isOverdue(
        deadline: deadline,
        isCompleted: isCompleted,
      );

  double get dynamicPriorityScore => PriorityCalculator.calculateScore(
        priority: priority,
        deadline: deadline,
        taskDate: taskDate,
        isCompleted: isCompleted,
      );

  PriorityScoreBreakdown get priorityBreakdown =>
      PriorityCalculator.calculateBreakdown(
        priority: priority,
        deadline: deadline,
        taskDate: taskDate,
        isCompleted: isCompleted,
      );

  String get urgencyLabel => PriorityCalculator.urgencyLabel(
        priority: priority,
        deadline: deadline,
        taskDate: taskDate,
        isCompleted: isCompleted,
      );

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    final daysRaw = map[DbConstants.colRecurrenceDays] as String?;
    final parsedDays = (daysRaw == null || daysRaw.trim().isEmpty)
        ? <int>[]
        : daysRaw
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .toList();

    return TaskModel(
      id: map[DbConstants.colId] as int?,
      userId: map[DbConstants.colUserId] as int?,
      title: map[DbConstants.colTitle] as String,
      description: map[DbConstants.colDescription] as String?,
      taskDate: DateTime.parse(map[DbConstants.colTaskDate] as String),
      startTime: map[DbConstants.colStartTime] as String?,
      endTime: map[DbConstants.colEndTime] as String?,
      deadline: map[DbConstants.colDeadline] != null
          ? DateTime.parse(map[DbConstants.colDeadline] as String)
          : null,
      priority: map[DbConstants.colPriority] as int? ?? AppConstants.priorityMedium,
      categoryId: map[DbConstants.colCategoryId] as int?,
      isCompleted: (map[DbConstants.colIsCompleted] as int? ?? 0) == 1,
      completedAt: map[DbConstants.colCompletedAt] != null
          ? DateTime.parse(map[DbConstants.colCompletedAt] as String)
          : null,
      reminderEnabled: (map[DbConstants.colReminderEnabled] as int? ?? 0) == 1,
      reminderOffsetMinutes:
          map[DbConstants.colReminderOffsetMinutes] as int? ?? 0,
      reminderTime: map[DbConstants.colReminderTime] != null
          ? DateTime.parse(map[DbConstants.colReminderTime] as String)
          : null,
      recurrenceType: (map[DbConstants.colRecurrenceType] as String?) ??
          AppConstants.recurrenceNone,
      recurrenceInterval: map[DbConstants.colRecurrenceInterval] as int? ?? 1,
      recurrenceDays: parsedDays,
      createdAt: DateTime.parse(map[DbConstants.colCreatedAt] as String),
      updatedAt: DateTime.parse(map[DbConstants.colUpdatedAt] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colUserId: userId,
      DbConstants.colTitle: title,
      DbConstants.colDescription: description,
      DbConstants.colTaskDate: taskDate.toIso8601String(),
      DbConstants.colStartTime: startTime,
      DbConstants.colEndTime: endTime,
      DbConstants.colDeadline: deadline?.toIso8601String(),
      DbConstants.colPriority: priority,
      DbConstants.colCategoryId: categoryId,
      DbConstants.colIsCompleted: isCompleted ? 1 : 0,
      DbConstants.colCompletedAt: completedAt?.toIso8601String(),
      DbConstants.colReminderEnabled: reminderEnabled ? 1 : 0,
      DbConstants.colReminderOffsetMinutes: reminderOffsetMinutes,
      DbConstants.colReminderTime: reminderTime?.toIso8601String(),
      DbConstants.colRecurrenceType: recurrenceType,
      DbConstants.colRecurrenceInterval: recurrenceInterval,
      DbConstants.colRecurrenceDays:
          recurrenceDays.isEmpty ? null : recurrenceDays.join(','),
      DbConstants.colCreatedAt: createdAt.toIso8601String(),
      DbConstants.colUpdatedAt: updatedAt.toIso8601String(),
    };
  }

  TaskModel copyWith({
    int? id,
    int? userId,
    String? title,
    String? description,
    bool clearDescription = false,
    DateTime? taskDate,
    String? startTime,
    bool clearStartTime = false,
    String? endTime,
    bool clearEndTime = false,
    DateTime? deadline,
    bool clearDeadline = false,
    int? priority,
    int? categoryId,
    bool clearCategoryId = false,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? reminderEnabled,
    int? reminderOffsetMinutes,
    DateTime? reminderTime,
    bool clearReminderTime = false,
    String? recurrenceType,
    int? recurrenceInterval,
    List<int>? recurrenceDays,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TaskModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: clearDescription ? null : (description ?? this.description),
      taskDate: taskDate ?? this.taskDate,
      startTime: clearStartTime ? null : (startTime ?? this.startTime),
      endTime: clearEndTime ? null : (endTime ?? this.endTime),
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      priority: priority ?? this.priority,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderOffsetMinutes:
          reminderOffsetMinutes ?? this.reminderOffsetMinutes,
      reminderTime:
          clearReminderTime ? null : (reminderTime ?? this.reminderTime),
      recurrenceType: recurrenceType ?? this.recurrenceType,
      recurrenceInterval: recurrenceInterval ?? this.recurrenceInterval,
      recurrenceDays: recurrenceDays ?? this.recurrenceDays,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}