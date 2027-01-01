import '../core/constants/app_constants.dart';
import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/pomodoro_session_model.dart';

class PomodoroRepository {
  Future<int> insertSession(
    int userId,
    PomodoroSessionModel session,
  ) async {
    final db = await DatabaseHelper.instance.database;
    int? verifiedTaskId = session.taskId;
    if (verifiedTaskId != null) {
      final rows = await db.query(
        DbConstants.tableTasks,
        columns: [DbConstants.colId],
        where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
        whereArgs: [verifiedTaskId, userId],
        limit: 1,
      );
      if (rows.isEmpty) {
        verifiedTaskId = null;
      }
    }

    final scopedSession = PomodoroSessionModel(
      userId: userId,
      taskId: verifiedTaskId,
      sessionType: session.sessionType,
      durationMinutes: session.durationMinutes,
      completedAt: session.completedAt,
      isCompleted: session.isCompleted,
    );

    return db.insert(DbConstants.tablePomodoroSessions, scopedSession.toMap());
  }

  Future<List<PomodoroSessionModel>> getAllSessions(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tablePomodoroSessions,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      orderBy: '${DbConstants.colCompletedAt} DESC',
    );
    return rows.map(PomodoroSessionModel.fromMap).toList();
  }

  Future<List<PomodoroSessionModel>> getSessionsForDate(
    int userId,
    DateTime date,
  ) async {
    final db = await DatabaseHelper.instance.database;
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final rows = await db.query(
      DbConstants.tablePomodoroSessions,
      where:
          '${DbConstants.colUserId} = ? AND ${DbConstants.colCompletedAt} >= ? AND ${DbConstants.colCompletedAt} < ?',
      whereArgs: [userId, start.toIso8601String(), end.toIso8601String()],
      orderBy: '${DbConstants.colCompletedAt} DESC',
    );
    return rows.map(PomodoroSessionModel.fromMap).toList();
  }

  Future<List<PomodoroSessionModel>> getRecentSessions(
    int userId, {
    int limit = 10,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tablePomodoroSessions,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      orderBy: '${DbConstants.colCompletedAt} DESC',
      limit: limit,
    );
    return rows.map(PomodoroSessionModel.fromMap).toList();
  }

  Future<List<PomodoroSessionModel>> getFocusSessionsInRange(
    int userId, {
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tablePomodoroSessions,
      where:
          '${DbConstants.colUserId} = ? AND ${DbConstants.colSessionType} = ? AND ${DbConstants.colIsCompleted} = 1 AND ${DbConstants.colCompletedAt} >= ? AND ${DbConstants.colCompletedAt} < ?',
      whereArgs: [
        userId,
        AppConstants.sessionFocus,
        start.toIso8601String(),
        end.toIso8601String(),
      ],
      orderBy: '${DbConstants.colCompletedAt} DESC',
    );
    return rows.map(PomodoroSessionModel.fromMap).toList();
  }

  Future<int> deleteSession(int userId, int id) async {
    final db = await DatabaseHelper.instance.database;
    return db.delete(
      DbConstants.tablePomodoroSessions,
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [id, userId],
    );
  }
}