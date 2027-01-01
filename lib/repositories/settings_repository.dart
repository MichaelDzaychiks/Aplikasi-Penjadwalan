import '../core/constants/db_constants.dart';
import '../database/database_helper.dart';
import '../models/app_settings_model.dart';
import '../models/user_profile_model.dart';

class SettingsRepository {
  Future<UserProfileModel> getProfile(
    int userId, {
    String fallbackName = 'Pengguna',
  }) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableUserProfile,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (rows.isEmpty) {
      await DatabaseHelper.instance.seedDefaultProfileAndSettingsForUser(
        db,
        userId: userId,
        displayName: fallbackName,
      );
      final seeded = await db.query(
        DbConstants.tableUserProfile,
        where: '${DbConstants.colUserId} = ?',
        whereArgs: [userId],
        limit: 1,
      );
      return UserProfileModel.fromMap(seeded.first);
    }

    return UserProfileModel.fromMap(rows.first);
  }

  Future<int> saveProfile(int userId, UserProfileModel profile) async {
    final db = await DatabaseHelper.instance.database;
    final existing = await db.query(
      DbConstants.tableUserProfile,
      columns: [DbConstants.colId],
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      limit: 1,
    );

    final data = {
      DbConstants.colUserId: userId,
      DbConstants.colName: profile.name,
      DbConstants.colTagline: profile.tagline,
      DbConstants.colAvatarPath: profile.avatarPath,
      DbConstants.colUpdatedAt: profile.updatedAt.toIso8601String(),
    };

    if (existing.isEmpty) {
      return db.insert(DbConstants.tableUserProfile, data);
    }

    return db.update(
      DbConstants.tableUserProfile,
      data,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
    );
  }

  Future<AppSettingsModel> getSettings(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DbConstants.tableAppSettings,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (rows.isEmpty) {
      await DatabaseHelper.instance.seedDefaultProfileAndSettingsForUser(
        db,
        userId: userId,
        displayName: 'Pengguna',
      );
      final seeded = await db.query(
        DbConstants.tableAppSettings,
        where: '${DbConstants.colUserId} = ?',
        whereArgs: [userId],
        limit: 1,
      );
      return AppSettingsModel.fromMap(seeded.first);
    }

    return AppSettingsModel.fromMap(rows.first);
  }

  Future<int> saveSettings(int userId, AppSettingsModel settings) async {
    final db = await DatabaseHelper.instance.database;
    final existing = await db.query(
      DbConstants.tableAppSettings,
      columns: [DbConstants.colId],
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
      limit: 1,
    );

    final data = {
      DbConstants.colUserId: userId,
      DbConstants.colThemeMode: settings.themeMode,
      DbConstants.colAccentColorHex: settings.accentColorHex,
      DbConstants.colFocusMinutes: settings.focusMinutes,
      DbConstants.colShortBreakMinutes: settings.shortBreakMinutes,
      DbConstants.colLongBreakMinutes: settings.longBreakMinutes,
      DbConstants.colSessionsBeforeLongBreak: settings.sessionsBeforeLongBreak,
      DbConstants.colNotificationsEnabled:
          settings.notificationsEnabled ? 1 : 0,
      DbConstants.colDefaultReminderOffset: settings.defaultReminderOffset,
    };

    if (existing.isEmpty) {
      return db.insert(DbConstants.tableAppSettings, data);
    }

    return db.update(
      DbConstants.tableAppSettings,
      data,
      where: '${DbConstants.colUserId} = ?',
      whereArgs: [userId],
    );
  }
}