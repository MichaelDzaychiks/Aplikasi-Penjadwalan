import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/category_model.dart';

class CategoryRepository {
  Future<List<CategoryModel>> getAllCategories(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableCategories,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      orderBy: '${DbConstants.colIsDefault} DESC, ${DbConstants.colName} ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<List<CategoryModel>> getTaskCategories(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableCategories,
      where:
          "${DbConstants.colUserId} = ? AND (${DbConstants.colType} = 'task' OR ${DbConstants.colType} = 'both')",
      whereArgs: [userId],
      orderBy: '${DbConstants.colIsDefault} DESC, ${DbConstants.colName} ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<List<CategoryModel>> getNoteCategories(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableCategories,
      where:
          "${DbConstants.colUserId} = ? AND (${DbConstants.colType} = 'note' OR ${DbConstants.colType} = 'both')",
      whereArgs: [userId],
      orderBy: '${DbConstants.colIsDefault} DESC, ${DbConstants.colName} ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<CategoryModel?> getCategoryById(int userId, int id) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableCategories,
      where: '${DbConstants.colUserId} = ? AND ${DbConstants.colId} = ?',
      whereArgs: [userId, id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CategoryModel.fromMap(rows.first);
  }

  Future<int> insertCategory(int userId, CategoryModel category) async {
    final db = await DatabaseHelper.instance.database;
    final scopedData = category.copyWith(userId: userId).toMap()
      ..remove(DbConstants.colId);
    return db.insert(DbConstants.tableCategories, scopedData);
  }

  Future<int> updateCategory(int userId, CategoryModel category) async {
    if (category.id == null) return 0;
    final db = await DatabaseHelper.instance.database;
    return db.update(
      DbConstants.tableCategories,
      category.copyWith(userId: userId).toMap(),
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [category.id!, userId],
    );
  }

  Future<int> deleteCategory(int userId, int id) async {
    final db = await DatabaseHelper.instance.database;
    return db.delete(
      DbConstants.tableCategories,
      where: '${DbConstants.colId} = ? AND ${DbConstants.colUserId} = ?',
      whereArgs: [id, userId],
    );
  }
}