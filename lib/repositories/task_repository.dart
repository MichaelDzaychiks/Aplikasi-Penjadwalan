import 'package:sqflite/sqflite.dart';
import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/task_completion_log_model.dart';
import '../models/task_model.dart';

class TaskRepository {
  Future<List<TaskModel>> getAllTasks(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableTasks,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      orderBy:
          '${DbConstants.colTaskDate} ASC, ${DbConstants.colStartTime} ASC, ${DbConstants.colId} DESC',
    );
    return rows.map(TaskModel.fromMap).toList();
  }

  Future<TaskModel?> getTaskById(int userId, int id) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableTasks,
      where: '${DbConstants.colUserId} = ? AND ${DbConstants.colId} = ?',
      whereArgs: [userId, id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return TaskModel.fromMap(rows.first);
  }

  Future<List<TaskModel>> getTasksForDate(int userId, DateTime date) async {
    final db = await DatabaseHelper.instance.database;
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final rows = await db.query(
      DbConstants.tableTasks,
      where:
          '${DbConstants.colUserId} = ? AND ${DbConstants.colTaskDate} >= ? AND ${DbConstants.colTaskDate} < ?',
      whereArgs: [userId, start.toIso8601String(), end.toIso8601String()],
      orderBy: '${DbConstants.colStartTime} ASC, ${DbConstants.colPriority} DESC',
    );
    return rows.map(TaskModel.fromMap).toList();
  }

  Future<List<TaskModel>> getActiveTasksWithReminders(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableTasks,
      where:
          '${DbConstants.colUserId} = ? AND ${DbConstants.colIsCompleted} = 0 AND ${DbConstants.colReminderEnabled} = 1 AND ${DbConstants.colReminderTime} IS NOT NULL',
      whereArgs: [userId],
    );
    return rows.map(TaskModel.fromMap).toList();
  }

  Future<int> insertTask(int userId, TaskModel task) async {
    final db = await DatabaseHelper.instance.database;
    if (task.categoryId != null) {
      await _assertCategoryOwnership(db, userId, task.categoryId!);
    }
    final scopedData = task.copyWith(userId: userId).toMap()
      ..remove(DbConstants.colId);
    return db.insert(DbConstants.tableTasks, scopedData);
  }

  Future<int> updateTask(int userId, TaskModel task) async {
    if (task.id == null) return 0;
    final db = await DatabaseHelper.instance.database;
    if (task.categoryId != null) {
      await _assertCategoryOwnership(db, userId, task.categoryId!);
    }
    return db.update(
      DbConstants.tableTasks,
      task.copyWith(userId: userId).toMap(),
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [task.id!, userId],
    );
  }

  Future<int> deleteTask(int userId, int id) async {
    final db = await DatabaseHelper.instance.database;
    return db.delete(
      DbConstants.tableTasks,
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [id, userId],
    );
  }

  Future<int> insertCompletionLog(
    int userId,
    TaskCompletionLogModel log,
  ) async {
    final db = await DatabaseHelper.instance.database;
    int? verifiedTaskId = log.taskId;
    if (verifiedTaskId != null) {
      final ownsTask = await _taskBelongsToUser(db, userId, verifiedTaskId);
      if (!ownsTask) {
        throw StateError('Tugas tidak ditemukan atau bukan milik akun aktif.');
      }
    }

    final scopedLog = TaskCompletionLogModel(
      userId: userId,
      taskId: verifiedTaskId,
      taskTitleSnapshot: log.taskTitleSnapshot,
      completedAt: log.completedAt,
      wasOnTime: log.wasOnTime,
    );

    return db.insert(DbConstants.tableTaskCompletionLogs, scopedLog.toMap());
  }

  Future<List<TaskCompletionLogModel>> getAllCompletionLogs(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableTaskCompletionLogs,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      orderBy: '${DbConstants.colCompletedAt} DESC',
    );
    return rows.map(TaskCompletionLogModel.fromMap).toList();
  }

  Future<List<TaskCompletionLogModel>> getCompletionLogsInRange(
    int userId, {
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableTaskCompletionLogs,
      where:
          '${DbConstants.colUserId} = ? AND ${DbConstants.colCompletedAt} >= ? AND ${DbConstants.colCompletedAt} < ?',
      whereArgs: [userId, start.toIso8601String(), end.toIso8601String()],
      orderBy: '${DbConstants.colCompletedAt} DESC',
    );
    return rows.map(TaskCompletionLogModel.fromMap).toList();
  }

  Future<int> deleteLatestCompletionLogForTask(int userId, int taskId) async {
    final db = await DatabaseHelper.instance.database;
    return db.rawDelete('''
      DELETE FROM ${DbConstants.tableTaskCompletionLogs}
      WHERE ${DbConstants.colId} = (
        SELECT ${DbConstants.colId}
        FROM ${DbConstants.tableTaskCompletionLogs}
        WHERE ${DbConstants.colUserId} = ? AND ${DbConstants.colTaskId} = ?
        ORDER BY ${DbConstants.colCompletedAt} DESC, ${DbConstants.colId} DESC
        LIMIT 1
      )
    ''', [userId, taskId]);
  }

  Future<void> _assertCategoryOwnership(
    Database db,
    int userId,
    int categoryId,
  ) async {
    final rows = await db.query(
      DbConstants.tableCategories,
      columns: [DbConstants.colId],
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [categoryId, userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Kategori tidak ditemukan atau bukan milik akun aktif.');
    }
  }

  Future<bool> _taskBelongsToUser(
    Database db,
    int userId,
    int taskId,
  ) async {
    final rows = await db.query(
      DbConstants.tableTasks,
      columns: [DbConstants.colId],
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [taskId, userId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }
}