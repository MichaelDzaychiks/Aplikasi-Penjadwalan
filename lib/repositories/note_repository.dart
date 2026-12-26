import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/note_model.dart';

class NoteRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<NoteModel>> getAllNotes() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tableNotes,
      orderBy:
          '${DbConstants.colIsPinned} DESC, ${DbConstants.colUpdatedAt} DESC',
    );
    return maps.map(NoteModel.fromMap).toList();
  }

  Future<int> insertNote(NoteModel note) async {
    final db = await _dbHelper.database;
    return db.insert(DbConstants.tableNotes, note.toMap());
  }

  Future<int> updateNote(NoteModel note) async {
    final db = await _dbHelper.database;
    return db.update(
      DbConstants.tableNotes,
      note.toMap(),
      where: '${DbConstants.colId} = ?',
      whereArgs: [note.id],
    );
  }

  Future<int> deleteNote(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DbConstants.tableNotes,
      where: '${DbConstants.colId} = ?',
      whereArgs: [id],
    );
  }
}