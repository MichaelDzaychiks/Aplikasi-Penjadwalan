import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/pomodoro_session_model.dart';

class PomodoroRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> insertSession(PomodoroSessionModel session) async {
    final db = await _dbHelper.database;
    return db.insert(DbConstants.tablePomodoroSessions, session.toMap());
  }

  Future<List<PomodoroSessionModel>> getAllSessions() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tablePomodoroSessions,
      orderBy: '${DbConstants.colCompletedAt} DESC',
    );
    return maps.map(PomodoroSessionModel.fromMap).toList();
  }

  Future<List<PomodoroSessionModel>> getSessionsBetween(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tablePomodoroSessions,
      where:
          '${DbConstants.colCompletedAt} >= ? AND ${DbConstants.colCompletedAt} <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: '${DbConstants.colCompletedAt} DESC',
    );
    return maps.map(PomodoroSessionModel.fromMap).toList();
  }
}