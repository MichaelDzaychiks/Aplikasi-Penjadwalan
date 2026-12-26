import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/db_constants.dart';

class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, DbConstants.databaseName);

    return openDatabase(
      path,
      version: DbConstants.databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${DbConstants.tableCategories} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colName} TEXT NOT NULL,
        ${DbConstants.colColorHex} TEXT NOT NULL,
        ${DbConstants.colIconCode} INTEGER NOT NULL,
        ${DbConstants.colType} TEXT NOT NULL DEFAULT 'both',
        ${DbConstants.colIsDefault} INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableTasks} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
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
        FOREIGN KEY (${DbConstants.colCategoryId})
          REFERENCES ${DbConstants.tableCategories}(${DbConstants.colId})
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableTaskCompletionLogs} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colTaskId} INTEGER,
        ${DbConstants.colTaskTitleSnapshot} TEXT NOT NULL,
        ${DbConstants.colCompletedAt} TEXT NOT NULL,
        ${DbConstants.colWasOnTime} INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (${DbConstants.colTaskId})
          REFERENCES ${DbConstants.tableTasks}(${DbConstants.colId})
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableNotes} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colTitle} TEXT NOT NULL,
        ${DbConstants.colContent} TEXT NOT NULL,
        ${DbConstants.colCategoryId} INTEGER,
        ${DbConstants.colColorHex} TEXT,
        ${DbConstants.colIsPinned} INTEGER NOT NULL DEFAULT 0,
        ${DbConstants.colCreatedAt} TEXT NOT NULL,
        ${DbConstants.colUpdatedAt} TEXT NOT NULL,
        FOREIGN KEY (${DbConstants.colCategoryId})
          REFERENCES ${DbConstants.tableCategories}(${DbConstants.colId})
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tablePomodoroSessions} (
        ${DbConstants.colId} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${DbConstants.colTaskId} INTEGER,
        ${DbConstants.colSessionType} TEXT NOT NULL,
        ${DbConstants.colDurationMinutes} INTEGER NOT NULL,
        ${DbConstants.colCompletedAt} TEXT NOT NULL,
        ${DbConstants.colIsCompleted} INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (${DbConstants.colTaskId})
          REFERENCES ${DbConstants.tableTasks}(${DbConstants.colId})
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableUserProfile} (
        ${DbConstants.colId} INTEGER PRIMARY KEY CHECK (${DbConstants.colId} = 1),
        ${DbConstants.colName} TEXT NOT NULL,
        ${DbConstants.colTagline} TEXT NOT NULL,
        ${DbConstants.colAvatarPath} TEXT,
        ${DbConstants.colUpdatedAt} TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${DbConstants.tableAppSettings} (
        ${DbConstants.colId} INTEGER PRIMARY KEY CHECK (${DbConstants.colId} = 1),
        ${DbConstants.colThemeMode} TEXT NOT NULL DEFAULT 'system',
        ${DbConstants.colAccentColorHex} TEXT NOT NULL DEFAULT '#4F46E5',
        ${DbConstants.colFocusMinutes} INTEGER NOT NULL DEFAULT 25,
        ${DbConstants.colShortBreakMinutes} INTEGER NOT NULL DEFAULT 5,
        ${DbConstants.colLongBreakMinutes} INTEGER NOT NULL DEFAULT 15,
        ${DbConstants.colSessionsBeforeLongBreak} INTEGER NOT NULL DEFAULT 4,
        ${DbConstants.colNotificationsEnabled} INTEGER NOT NULL DEFAULT 1,
        ${DbConstants.colDefaultReminderOffset} INTEGER NOT NULL DEFAULT 15
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_tasks_date ON ${DbConstants.tableTasks}(${DbConstants.colTaskDate})',
    );
    await db.execute(
      'CREATE INDEX idx_tasks_completed ON ${DbConstants.tableTasks}(${DbConstants.colIsCompleted})',
    );
    await db.execute(
      'CREATE INDEX idx_logs_completed_at ON ${DbConstants.tableTaskCompletionLogs}(${DbConstants.colCompletedAt})',
    );
    await db.execute(
      'CREATE INDEX idx_notes_pinned ON ${DbConstants.tableNotes}(${DbConstants.colIsPinned})',
    );
    await db.execute(
      'CREATE INDEX idx_pomodoro_date ON ${DbConstants.tablePomodoroSessions}(${DbConstants.colCompletedAt})',
    );

    await _seedInitialData(db);
  }

  Future<void> _seedInitialData(Database db) async {
    final nowIso = DateTime.now().toIso8601String();

    final defaultCategories = [
      {
        DbConstants.colName: 'Kuliah',
        DbConstants.colColorHex: '#4F46E5',
        DbConstants.colIconCode: 0xe559,
        DbConstants.colType: 'both',
        DbConstants.colIsDefault: 1,
      },
      {
        DbConstants.colName: 'Pekerjaan',
        DbConstants.colColorHex: '#0EA5E9',
        DbConstants.colIconCode: 0xe6f2,
        DbConstants.colType: 'both',
        DbConstants.colIsDefault: 1,
      },
      {
        DbConstants.colName: 'Pribadi',
        DbConstants.colColorHex: '#10B981',
        DbConstants.colIconCode: 0xe491,
        DbConstants.colType: 'both',
        DbConstants.colIsDefault: 1,
      },
      {
        DbConstants.colName: 'Kesehatan',
        DbConstants.colColorHex: '#EF4444',
        DbConstants.colIconCode: 0xe25b,
        DbConstants.colType: 'task',
        DbConstants.colIsDefault: 1,
      },
      {
        DbConstants.colName: 'Ide & Catatan',
        DbConstants.colColorHex: '#F59E0B',
        DbConstants.colIconCode: 0xe37c,
        DbConstants.colType: 'note',
        DbConstants.colIsDefault: 1,
      },
    ];

    for (final category in defaultCategories) {
      await db.insert(DbConstants.tableCategories, category);
    }

    await db.insert(DbConstants.tableUserProfile, {
      DbConstants.colId: 1,
      DbConstants.colName: 'Pengguna',
      DbConstants.colTagline: 'Fokus dan produktif setiap hari',
      DbConstants.colAvatarPath: null,
      DbConstants.colUpdatedAt: nowIso,
    });

    await db.insert(DbConstants.tableAppSettings, {
      DbConstants.colId: 1,
      DbConstants.colThemeMode: AppConstants.themeSystem,
      DbConstants.colAccentColorHex: '#4F46E5',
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

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < newVersion) {
      await _onConfigure(db);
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