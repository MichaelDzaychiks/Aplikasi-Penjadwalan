import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/task_completion_log_model.dart';
import '../models/task_model.dart';

class TaskRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<TaskModel>> getAllTasks() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tableTasks,
      orderBy: '${DbConstants.colCreatedAt} DESC',
    );
    return maps.map(TaskModel.fromMap).toList();
  }

  Future<TaskModel?> getTaskById(int id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tableTasks,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return TaskModel.fromMap(maps.first);
  }

  Future<int> insertTask(TaskModel task) async {
    final db = await _dbHelper.database;
    return db.insert(DbConstants.tableTasks, task.toMap());
  }

  Future<int> updateTask(TaskModel task) async {
    final db = await _dbHelper.database;
    return db.update(
      DbConstants.tableTasks,
      task.toMap(),
      where: '${DbConstants.colId} = ?',
      whereArgs: [task.id],
    );
  }

  Future<int> deleteTask(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DbConstants.tableTasks,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
    );
  }

  Future<int> insertCompletionLog(TaskCompletionLogModel log) async {
    final db = await _dbHelper.database;
    return db.insert(DbConstants.tableTaskCompletionLogs, log.toMap());
  }

  Future<List<TaskCompletionLogModel>> getCompletionLogs({
    DateTime? start,
    DateTime? end,
  }) async {
    final db = await _dbHelper.database;
    if (start != null && end != null) {
      final maps = await db.query(
        DbConstants.tableTaskCompletionLogs,
        where: '${DbConstants.colCompletedAt} >= ? AND ${DbConstants.colCompletedAt} <= ?',
        whereArgs: [start.toIso8601String(), end.toIso8601String()],
        orderBy: '${DbConstants.colCompletedAt} DESC',
      );
      return maps.map(TaskCompletionLogModel.fromMap).toList();
    }
    final maps = await db.query(
      DbConstants.tableTaskCompletionLogs,
      orderBy: '${DbConstants.colCompletedAt} DESC',
    );
    return maps.map(TaskCompletionLogModel.fromMap).toList();
  }
}