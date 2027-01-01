import 'package:sqflite/sqflite.dart';
import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/note_model.dart';

class NoteRepository {
  Future<List<NoteModel>> getAllNotes(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableNotes,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      orderBy: '${DbConstants.colIsPinned} DESC, ${DbConstants.colUpdatedAt} DESC',
    );
    return rows.map(NoteModel.fromMap).toList();
  }

  Future<NoteModel?> getNoteById(int userId, int id) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableNotes,
      where: '${DbConstants.colUserId} = ? AND ${DbConstants.colId} = ?',
      whereArgs: [userId, id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return NoteModel.fromMap(rows.first);
  }

  Future<int> insertNote(int userId, NoteModel note) async {
    final db = await DatabaseHelper.instance.database;
    if (note.categoryId != null) {
      await _assertCategoryOwnership(db, userId, note.categoryId!);
    }
    final scopedData = note.copyWith(userId: userId).toMap()
      ..remove(DbConstants.colId);
    return db.insert(DbConstants.tableNotes, scopedData);
  }

  Future<int> updateNote(int userId, NoteModel note) async {
    if (note.id == null) return 0;
    final db = await DatabaseHelper.instance.database;
    if (note.categoryId != null) {
      await _assertCategoryOwnership(db, userId, note.categoryId!);
    }
    return db.update(
      DbConstants.tableNotes,
      note.copyWith(userId: userId).toMap(),
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [note.id!, userId],
    );
  }

  Future<int> deleteNote(int userId, int id) async {
    final db = await DatabaseHelper.instance.database;
    return db.delete(
      DbConstants.tableNotes,
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [id, userId],
    );
  }

  Future<int> updatePinStatus(int userId, int id, bool isPinned) async {
    final db = await DatabaseHelper.instance.database;
    return db.update(
      DbConstants.tableNotes,
      {
        DbConstants.colIsPinned: isPinned ? 1 : 0,
        DbConstants.colUpdatedAt: DateTime.now().toIso8601String(),
      },
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [id, userId],
    );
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
}