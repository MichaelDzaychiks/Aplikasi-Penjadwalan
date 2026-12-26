import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<CategoryModel>> getAll({String? type}) async {
    final db = await _dbHelper.database;
    final maps = type == null
        ? await db.query(
            DbConstants.tableCategories,
            orderBy: '${DbConstants.colIsDefault} DESC, ${DbConstants.colName} ASC',
          )
        : await db.query(
            DbConstants.tableCategories,
            where: '${DbConstants.colType} = ? OR ${DbConstants.colType} = ?',
            whereArgs: [type, 'both'],
            orderBy: '${DbConstants.colIsDefault} DESC, ${DbConstants.colName} ASC',
          );
    return maps.map(CategoryModel.fromMap).toList();
  }

  Future<int> insert(CategoryModel category) async {
    final db = await _dbHelper.database;
    return db.insert(DbConstants.tableCategories, category.toMap());
  }

  Future<int> update(CategoryModel category) async {
    final db = await _dbHelper.database;
    return db.update(
      DbConstants.tableCategories,
      category.toMap(),
      where: '${DbConstants.colId} = ?',
      whereArgs: [category.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DbConstants.tableCategories,
      where: '${DbConstants.colId} = ? AND ${DbConstants.colIsDefault} = 0',
      whereArgs: [id],
    );
  }
}