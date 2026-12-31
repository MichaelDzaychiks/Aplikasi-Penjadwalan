import '../core/constants/db_constants.dart';

class PomodoroSessionModel {
  final int? id;
  final int? userId;
  final int? taskId;
  final String sessionType;
  final int durationMinutes;
  final DateTime completedAt;
  final bool isCompleted;

  const PomodoroSessionModel({
    this.id,
    this.userId,
    this.taskId,
    required this.sessionType,
    required this.durationMinutes,
    required this.completedAt,
    this.isCompleted = true,
  });

  factory PomodoroSessionModel.fromMap(Map<String, dynamic> map) {
    return PomodoroSessionModel(
      id: map[DbConstants.colId] as int?,
      userId: map[DbConstants.colUserId] as int?,
      taskId: map[DbConstants.colTaskId] as int?,
      sessionType: map[DbConstants.colSessionType] as String,
      durationMinutes: map[DbConstants.colDurationMinutes] as int,
      completedAt: DateTime.parse(map[DbConstants.colCompletedAt] as String),
      isCompleted: (map[DbConstants.colIsCompleted] as int? ?? 1) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colUserId: userId,
      DbConstants.colTaskId: taskId,
      DbConstants.colSessionType: sessionType,
      DbConstants.colDurationMinutes: durationMinutes,
      DbConstants.colCompletedAt: completedAt.toIso8601String(),
      DbConstants.colIsCompleted: isCompleted ? 1 : 0,
    };
  }
}