import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/db_constants.dart';

class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  String? _lastBackupPath;
  String? get lastBackupPath => _lastBackupPath;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, DbConstants.databaseName);

    String? preMigrationBackupPath;
    if (await File(path).exists()) {
      preMigrationBackupPath = await _prepareBackupIfUpgradeNeeded(path);
    }

    try {
      return await openDatabase(
        path,
        version: DbConstants.databaseVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    } catch (_) {
      if (preMigrationBackupPath != null) {
        await _restoreFromBackup(
          backupPath: preMigrationBackupPath,
          targetDbPath: path,
        );
      }
      rethrow;
    }
  }

  Future<String?> _prepareBackupIfUpgradeNeeded(String dbFilePath) async {
    Database? existingDb;
    try {
      existingDb = await openDatabase(dbFilePath);
      final versionRows = await existingDb.rawQuery('PRAGMA user_version');
      final currentVersion = Sqflite.firstIntValue(versionRows) ?? 0;

      if (currentVersion <= 0 || currentVersion >= DbConstants.databaseVersion) {
        await existingDb.close();
        return null;
      }

      await existingDb.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
      await existingDb.close();
      existingDb = null;

      final backupPath = await _createConsistentBackup(
        sourceDbPath: dbFilePath,
        fromVersion: currentVersion,
      );
      _lastBackupPath = backupPath;
      return backupPath;
    } catch (_) {
      if (existingDb != null && existingDb.isOpen) {
        await existingDb.close();
      }
      rethrow;
    }
  }

  Future<String> _createConsistentBackup({
    required String sourceDbPath,
    required int fromVersion,
  }) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(join(docsDir.path, 'db_backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final backupPath = join(
      backupDir.path,
      'priorix_v${fromVersion}_backup_$timestamp.db',
    );

    final mainFile = File(sourceDbPath);
    await mainFile.copy(backupPath);

    final walFile = File('$sourceDbPath-wal');
    if (await walFile.exists() && await walFile.length() > 0) {
      await walFile.copy('$backupPath-wal');
    }

    final shmFile = File('$sourceDbPath-shm');
    if (await shmFile.exists() && await shmFile.length() > 0) {
      await shmFile.copy('$backupPath-shm');
    }

    final verified = File(backupPath);
    if (!await verified.exists() || await verified.length() == 0) {
      throw const FileSystemException(
        'Gagal memverifikasi file backup database sebelum migrasi.',
      );
    }

    return backupPath;
  }

  Future<void> _restoreFromBackup({
    required String backupPath,
    required String targetDbPath,
  }) async {
    final targetWal = File('$targetDbPath-wal');
    if (await targetWal.exists()) {
      await targetWal.delete();
    }
    final targetShm = File('$targetDbPath-shm');
    if (await targetShm.exists()) {
      await targetShm.delete();
    }

    final backupMain = File(backupPath);
    if (await backupMain.exists()) {
      await backupMain.copy(targetDbPath);
    }

    final backupWal = File('$backupPath-wal');
    if (await backupWal.exists()) {
      await backupWal.copy('$targetDbPath-wal');
    }

    final backupShm = File('$backupPath-shm');
    if (await backupShm.exists()) {
      await backupShm.copy('$targetDbPath-shm');
    }
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createAuthTables(db);

    await db.execute('''
      CREATE TABLE ${DbConstants.tableCategories} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER,
        ${DbConstants.colName} TEXT NOT NULL,
        ${DbConstants.colColorHex} TEXT NOT NULL,
        ${DbConstants.colIconCode} INTEGER NOT NULL,
        ${DbConstants.colType} TEXT NOT NULL DEFAULT 'both',
        ${DbConstants.colIsDefault} INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableTasks} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER,
        ${DbConstants.colTitle} TEXT NOT NULL,
        ${DbConstants.colDescription} TEXT,
        ${DbConstants.colTaskDate} TEXT NOT NULL,
        ${DbConstants.colStartTime} TEXT,
        ${DbConstants.colEndTime} TEXT,
        ${DbConstants.colDeadline} TEXT,
        ${DbConstants.colPriority} INTEGER NOT NULL DEFAULT 2,
        ${DbConstants.colCategoryId} INTEGER,
        ${DbConstants.colIsCompleted} INTEGER NOT NULL DEFAULT 0,
        ${DbConstants.colCompletedAt} TEXT,
        ${DbConstants.colReminderEnabled} INTEGER NOT NULL DEFAULT 0,
        ${DbConstants.colReminderOffsetMinutes} INTEGER NOT NULL DEFAULT 0,
        ${DbConstants.colReminderTime} TEXT,
        ${DbConstants.colRecurrenceType} TEXT NOT NULL DEFAULT 'none',
        ${DbConstants.colRecurrenceInterval} INTEGER NOT NULL DEFAULT 1,
        ${DbConstants.colRecurrenceDays} TEXT,
        ${DbConstants.colCreatedAt} TEXT NOT NULL,
        ${DbConstants.colUpdatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE,
        FOREIGN KEY (${DbConstants.colCategoryId})
          REFERENCES ${DbConstants.tableCategories}(${DbConstants.colId})
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableTaskCompletionLogs} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER,
        ${DbConstants.colTaskId} INTEGER,
        ${DbConstants.colTaskTitleSnapshot} TEXT NOT NULL,
        ${DbConstants.colCompletedAt} TEXT NOT NULL,
        ${DbConstants.colWasOnTime} INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE,
        FOREIGN KEY (${DbConstants.colTaskId})
          REFERENCES ${DbConstants.tableTasks}(${DbConstants.colId})
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableNotes} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER,
        ${DbConstants.colTitle} TEXT NOT NULL,
        ${DbConstants.colContent} TEXT NOT NULL,
        ${DbConstants.colCategoryId} INTEGER,
        ${DbConstants.colColorHex} TEXT,
        ${DbConstants.colIsPinned} INTEGER NOT NULL DEFAULT 0,
        ${DbConstants.colCreatedAt} TEXT NOT NULL,
        ${DbConstants.colUpdatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE,
        FOREIGN KEY (${DbConstants.colCategoryId})
          REFERENCES ${DbConstants.tableCategories}(${DbConstants.colId})
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tablePomodoroSessions} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER,
        ${DbConstants.colTaskId} INTEGER,
        ${DbConstants.colSessionType} TEXT NOT NULL,
        ${DbConstants.colDurationMinutes} INTEGER NOT NULL,
        ${DbConstants.colCompletedAt} TEXT NOT NULL,
        ${DbConstants.colIsCompleted} INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE,
        FOREIGN KEY (${DbConstants.colTaskId})
          REFERENCES ${DbConstants.tableTasks}(${DbConstants.colId})
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableUserProfile} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER UNIQUE,
        ${DbConstants.colName} TEXT NOT NULL,
        ${DbConstants.colTagline} TEXT NOT NULL,
        ${DbConstants.colAvatarPath} TEXT,
        ${DbConstants.colUpdatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableAppSettings} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER UNIQUE,
        ${DbConstants.colThemeMode} TEXT NOT NULL DEFAULT 'system',
        ${DbConstants.colAccentColorHex} TEXT NOT NULL DEFAULT '#4F46E5',
        ${DbConstants.colFocusMinutes} INTEGER NOT NULL DEFAULT 25,
        ${DbConstants.colShortBreakMinutes} INTEGER NOT NULL DEFAULT 5,
        ${DbConstants.colLongBreakMinutes} INTEGER NOT NULL DEFAULT 15,
        ${DbConstants.colSessionsBeforeLongBreak} INTEGER NOT NULL DEFAULT 4,
        ${DbConstants.colNotificationsEnabled} INTEGER NOT NULL DEFAULT 1,
        ${DbConstants.colDefaultReminderOffset} INTEGER NOT NULL DEFAULT 15,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE
      )
    ''');

    await _createIndexes(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _migrateV1ToV2(db);
    }
  }

  Future<void> _migrateV1ToV2(Database db) async {
    await _createAuthTables(db);

    const userIdColDef =
        '${DbConstants.colUserId} INTEGER REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId}) ON DELETE CASCADE';

    await _addColumnIfNotExists(
      db,
      tableName: DbConstants.tableCategories,
      columnName: DbConstants.colUserId,
      columnDefinition: userIdColDef,
    );
    await _addColumnIfNotExists(
      db,
      tableName: DbConstants.tableTasks,
      columnName: DbConstants.colUserId,
      columnDefinition: userIdColDef,
    );
    await _addColumnIfNotExists(
      db,
      tableName: DbConstants.tableTaskCompletionLogs,
      columnName: DbConstants.colUserId,
      columnDefinition: userIdColDef,
    );
    await _addColumnIfNotExists(
      db,
      tableName: DbConstants.tableNotes,
      columnName: DbConstants.colUserId,
      columnDefinition: userIdColDef,
    );
    await _addColumnIfNotExists(
      db,
      tableName: DbConstants.tablePomodoroSessions,
      columnName: DbConstants.colUserId,
      columnDefinition: userIdColDef,
    );

    await _rebuildUserProfileTableIfNeeded(db);
    await _rebuildAppSettingsTableIfNeeded(db);
    await _createIndexes(db);
  }

  Future<void> _createAuthTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbConstants.tableUsers} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUsername} TEXT NOT NULL UNIQUE COLLATE NOCASE,
        ${DbConstants.colEmail} TEXT NOT NULL UNIQUE COLLATE NOCASE,
        ${DbConstants.colPasswordHash} TEXT NOT NULL,
        ${DbConstants.colPasswordSalt} TEXT NOT NULL,
        ${DbConstants.colRecoveryCodeHash} TEXT NOT NULL,
        ${DbConstants.colRecoveryCodeSalt} TEXT NOT NULL,
        ${DbConstants.colCreatedAt} TEXT NOT NULL,
        ${DbConstants.colUpdatedAt} TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DbConstants.tableAuthSessions} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER NOT NULL,
        ${DbConstants.colTokenHash} TEXT NOT NULL UNIQUE,
        ${DbConstants.colCreatedAt} TEXT NOT NULL,
        ${DbConstants.colLastActiveAt} TEXT NOT NULL,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _addColumnIfNotExists(
    Database db, {
    required String tableName,
    required String columnName,
    required String columnDefinition,
  }) async {
    final columns = await db.rawQuery('PRAGMA table_info($tableName)');
    final exists = columns.any((col) => col['name'] == columnName);
    if (!exists) {
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN $columnDefinition',
      );
    }
  }

  Future<void> _rebuildUserProfileTableIfNeeded(Database db) async {
    final columns =
        await db.rawQuery('PRAGMA table_info(${DbConstants.tableUserProfile})');
    final alreadyHasUserId =
        columns.any((col) => col['name'] == DbConstants.colUserId);
    if (alreadyHasUserId) return;

    const tempTable = '${DbConstants.tableUserProfile}_v2';
    await db.execute('DROP TABLE IF EXISTS $tempTable');
    await db.execute('''
      CREATE TABLE $tempTable (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER UNIQUE,
        ${DbConstants.colName} TEXT NOT NULL,
        ${DbConstants.colTagline} TEXT NOT NULL,
        ${DbConstants.colAvatarPath} TEXT,
        ${DbConstants.colUpdatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      INSERT INTO $tempTable (
        ${DbConstants.colUserId},
        ${DbConstants.colName},
        ${DbConstants.colTagline},
        ${DbConstants.colAvatarPath},
        ${DbConstants.colUpdatedAt}
      )
      SELECT
        NULL,
        ${DbConstants.colName},
        ${DbConstants.colTagline},
        ${DbConstants.colAvatarPath},
        ${DbConstants.colUpdatedAt}
      FROM ${DbConstants.tableUserProfile}
    ''');

    await db.execute('DROP TABLE ${DbConstants.tableUserProfile}');
    await db.execute(
      'ALTER TABLE $tempTable RENAME TO ${DbConstants.tableUserProfile}',
    );
  }

  Future<void> _rebuildAppSettingsTableIfNeeded(Database db) async {
    final columns =
        await db.rawQuery('PRAGMA table_info(${DbConstants.tableAppSettings})');
    final alreadyHasUserId =
        columns.any((col) => col['name'] == DbConstants.colUserId);
    if (alreadyHasUserId) return;

    const tempTable = '${DbConstants.tableAppSettings}_v2';
    await db.execute('DROP TABLE IF EXISTS $tempTable');
    await db.execute('''
      CREATE TABLE $tempTable (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colUserId} INTEGER UNIQUE,
        ${DbConstants.colThemeMode} TEXT NOT NULL DEFAULT 'system',
        ${DbConstants.colAccentColorHex} TEXT NOT NULL DEFAULT '#4F46E5',
        ${DbConstants.colFocusMinutes} INTEGER NOT NULL DEFAULT 25,
        ${DbConstants.colShortBreakMinutes} INTEGER NOT NULL DEFAULT 5,
        ${DbConstants.colLongBreakMinutes} INTEGER NOT NULL DEFAULT 15,
        ${DbConstants.colSessionsBeforeLongBreak} INTEGER NOT NULL DEFAULT 4,
        ${DbConstants.colNotificationsEnabled} INTEGER NOT NULL DEFAULT 1,
        ${DbConstants.colDefaultReminderOffset} INTEGER NOT NULL DEFAULT 15,
        FOREIGN KEY (${DbConstants.colUserId})
          REFERENCES ${DbConstants.tableUsers}(${DbConstants.colId})
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      INSERT INTO $tempTable (
        ${DbConstants.colUserId},
        ${DbConstants.colThemeMode},
        ${DbConstants.colAccentColorHex},
        ${DbConstants.colFocusMinutes},
        ${DbConstants.colShortBreakMinutes},
        ${DbConstants.colLongBreakMinutes},
        ${DbConstants.colSessionsBeforeLongBreak},
        ${DbConstants.colNotificationsEnabled},
        ${DbConstants.colDefaultReminderOffset}
      )
      SELECT
        NULL,
        ${DbConstants.colThemeMode},
        ${DbConstants.colAccentColorHex},
        ${DbConstants.colFocusMinutes},
        ${DbConstants.colShortBreakMinutes},
        ${DbConstants.colLongBreakMinutes},
        ${DbConstants.colSessionsBeforeLongBreak},
        ${DbConstants.colNotificationsEnabled},
        ${DbConstants.colDefaultReminderOffset}
      FROM ${DbConstants.tableAppSettings}
    ''');

    await db.execute('DROP TABLE ${DbConstants.tableAppSettings}');
    await db.execute(
      'ALTER TABLE $tempTable RENAME TO ${DbConstants.tableAppSettings}',
    );
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_auth_sessions_user ON ${DbConstants.tableAuthSessions}(${DbConstants.colUserId})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_categories_user ON ${DbConstants.tableCategories}(${DbConstants.colUserId})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tasks_date ON ${DbConstants.tableTasks}(${DbConstants.colTaskDate})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tasks_completed ON ${DbConstants.tableTasks}(${DbConstants.colIsCompleted})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tasks_user_date ON ${DbConstants.tableTasks}(${DbConstants.colUserId}, ${DbConstants.colTaskDate})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_logs_completed_at ON ${DbConstants.tableTaskCompletionLogs}(${DbConstants.colCompletedAt})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_logs_user_date ON ${DbConstants.tableTaskCompletionLogs}(${DbConstants.colUserId}, ${DbConstants.colCompletedAt})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_notes_pinned ON ${DbConstants.tableNotes}(${DbConstants.colIsPinned})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_notes_user_pinned ON ${DbConstants.tableNotes}(${DbConstants.colUserId}, ${DbConstants.colIsPinned})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_pomodoro_date ON ${DbConstants.tablePomodoroSessions}(${DbConstants.colCompletedAt})',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_pomodoro_user_date ON ${DbConstants.tablePomodoroSessions}(${DbConstants.colUserId}, ${DbConstants.colCompletedAt})',
    );
  }

  Future<bool> hasUnclaimedLegacyData() async {
    final db = await database;
    final tablesToCheck = [
      DbConstants.tableTasks,
      DbConstants.tableNotes,
      DbConstants.tableTaskCompletionLogs,
      DbConstants.tablePomodoroSessions,
      DbConstants.tableCategories,
      DbConstants.tableUserProfile,
      DbConstants.tableAppSettings,
    ];

    for (final table in tablesToCheck) {
      final result = await db.rawQuery(
        'SELECT COUNT(*) FROM $table WHERE ${DbConstants.colUserId} IS NULL',
      );
      if ((Sqflite.firstIntValue(result) ?? 0) > 0) {
        return true;
      }
    }
    return false;
  }

  Future<void> seedDefaultCategoriesForUser(
    DatabaseExecutor executor,
    int userId,
  ) async {
    final existingCount = Sqflite.firstIntValue(
      await executor.rawQuery(
        'SELECT COUNT(*) FROM ${DbConstants.tableCategories} WHERE ${DbConstants.colUserId} = ?',
        [userId],
      ),
    );
    if ((existingCount ?? 0) > 0) return;

    final defaultCategories = [
      {
        DbConstants.colUserId: userId,
        DbConstants.colName: 'Kuliah',
        DbConstants.colColorHex: '#5B67CA',
        DbConstants.colIconCode: 0xe559,
        DbConstants.colType: 'both',
        DbConstants.colIsDefault: 1,
      },
      {
        DbConstants.colUserId: userId,
        DbConstants.colName: 'Pekerjaan',
        DbConstants.colColorHex: '#4A90D9',
        DbConstants.colIconCode: 0xe6f2,
        DbConstants.colType: 'both',
        DbConstants.colIsDefault: 1,
      },
      {
        DbConstants.colUserId: userId,
        DbConstants.colName: 'Pribadi',
        DbConstants.colColorHex: '#4CA67A',
        DbConstants.colIconCode: 0xe491,
        DbConstants.colType: 'both',
        DbConstants.colIsDefault: 1,
      },
      {
        DbConstants.colUserId: userId,
        DbConstants.colName: 'Kesehatan',
        DbConstants.colColorHex: '#D96B6B',
        DbConstants.colIconCode: 0xe25b,
        DbConstants.colType: 'task',
        DbConstants.colIsDefault: 1,
      },
      {
        DbConstants.colUserId: userId,
        DbConstants.colName: 'Ide & Catatan',
        DbConstants.colColorHex: '#D4953F',
        DbConstants.colIconCode: 0xe37c,
        DbConstants.colType: 'note',
        DbConstants.colIsDefault: 1,
      },
    ];

    for (final category in defaultCategories) {
      await executor.insert(DbConstants.tableCategories, category);
    }
  }

  Future<void> seedDefaultProfileAndSettingsForUser(
    DatabaseExecutor executor, {
    required int userId,
    required String displayName,
    String? avatarPath,
  }) async {
    final nowIso = DateTime.now().toIso8601String();

    final profileCount = Sqflite.firstIntValue(
      await executor.rawQuery(
        'SELECT COUNT(*) FROM ${DbConstants.tableUserProfile} WHERE ${DbConstants.colUserId} = ?',
        [userId],
      ),
    );
    if ((profileCount ?? 0) == 0) {
      await executor.insert(DbConstants.tableUserProfile, {
        DbConstants.colUserId: userId,
        DbConstants.colName: displayName,
        DbConstants.colTagline: 'Fokus dan produktif setiap hari',
        DbConstants.colAvatarPath: avatarPath,
        DbConstants.colUpdatedAt: nowIso,
      });
    }

    final settingsCount = Sqflite.firstIntValue(
      await executor.rawQuery(
        'SELECT COUNT(*) FROM ${DbConstants.tableAppSettings} WHERE ${DbConstants.colUserId} = ?',
        [userId],
      ),
    );
    if ((settingsCount ?? 0) == 0) {
      await executor.insert(DbConstants.tableAppSettings, {
        DbConstants.colUserId: userId,
        DbConstants.colThemeMode: AppConstants.themeSystem,
        DbConstants.colAccentColorHex: '#5B67CA',
        DbConstants.colFocusMinutes: AppConstants.defaultFocusMinutes,
        DbConstants.colShortBreakMinutes: AppConstants.defaultShortBreakMinutes,
        DbConstants.colLongBreakMinutes: AppConstants.defaultLongBreakMinutes,
        DbConstants.colSessionsBeforeLongBreak:
            AppConstants.defaultSessionsBeforeLongBreak,
        DbConstants.colNotificationsEnabled: 1,
        DbConstants.colDefaultReminderOffset:
            AppConstants.defaultReminderOffsetMinutes,
      });
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}