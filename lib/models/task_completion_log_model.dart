import '../core/constants/db_constants.dart';

class TaskCompletionLogModel {
  final int? id;
  final int? userId;
  final int? taskId;
  final String taskTitleSnapshot;
  final DateTime completedAt;
  final bool wasOnTime;

  const TaskCompletionLogModel({
    this.id,
    this.userId,
    this.taskId,
    required this.taskTitleSnapshot,
    required this.completedAt,
    this.wasOnTime = true,
  });

  factory TaskCompletionLogModel.fromMap(Map<String, dynamic> map) {
    return TaskCompletionLogModel(
      id: map[DbConstants.colId] as int?,
      userId: map[DbConstants.colUserId] as int?,
      taskId: map[DbConstants.colTaskId] as int?,
      taskTitleSnapshot: map[DbConstants.colTaskTitleSnapshot] as String,
      completedAt: DateTime.parse(map[DbConstants.colCompletedAt] as String),
      wasOnTime: (map[DbConstants.colWasOnTime] as int? ?? 1) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colUserId: userId,
      DbConstants.colTaskId: taskId,
      DbConstants.colTaskTitleSnapshot: taskTitleSnapshot,
      DbConstants.colCompletedAt: completedAt.toIso8601String(),
      DbConstants.colWasOnTime: wasOnTime ? 1 : 0,
    };
  }
}