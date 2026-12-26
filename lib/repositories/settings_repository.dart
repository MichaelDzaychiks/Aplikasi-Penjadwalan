import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/app_settings_model.dart';
import '../models/user_profile_model.dart';

class SettingsRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<UserProfileModel> getUserProfile() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tableUserProfile,
      where: '${DbConstants.colId} = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (maps.isEmpty) {
      final fallback = UserProfileModel(
        name: 'Pengguna',
        tagline: 'Fokus dan produktif setiap hari',
        updatedAt: DateTime.now(),
      );
      await db.insert(DbConstants.tableUserProfile, fallback.toMap());
      return fallback;
    }
    return UserProfileModel.fromMap(maps.first);
  }

  Future<void> updateUserProfile(UserProfileModel profile) async {
    final db = await _dbHelper.database;
    await db.update(
      DbConstants.tableUserProfile,
      profile.toMap(),
      where: '${DbConstants.colId} = ?',
      whereArgs: [1],
    );
  }

  Future<AppSettingsModel> getAppSettings() async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      DbConstants.tableAppSettings,
      where: '${DbConstants.colId} = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (maps.isEmpty) {
      const fallback = AppSettingsModel();
      await db.insert(DbConstants.tableAppSettings, fallback.toMap());
      return fallback;
    }
    return AppSettingsModel.fromMap(maps.first);
  }

  Future<void> updateAppSettings(AppSettingsModel settings) async {
    final db = await _dbHelper.database;
    await db.update(
      DbConstants.tableAppSettings,
      settings.toMap(),
      where: '${DbConstants.colId} = ?',
      whereArgs: [1],
    );
  }
}