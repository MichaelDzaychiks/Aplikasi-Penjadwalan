class DbConstants {
  DbConstants._();

  static const String databaseName = 'priorix.db';
  static const int databaseVersion = 2;

  static const String tableUsers = 'users';
  static const String tableAuthSessions = 'auth_sessions';
  static const String tableCategories = 'categories';
  static const String tableTasks = 'tasks';
  static const String tableTaskCompletionLogs = 'task_completion_logs';
  static const String tableNotes = 'notes';
  static const String tablePomodoroSessions = 'pomodoro_sessions';
  static const String tableUserProfile = 'user_profile';
  static const String tableAppSettings = 'app_settings';

  static const String colId = 'id';
  static const String colUserId = 'user_id';
  static const String colUsername = 'username';
  static const String colEmail = 'email';
  static const String colPasswordHash = 'password_hash';
  static const String colPasswordSalt = 'password_salt';
  static const String colRecoveryCodeHash = 'recovery_code_hash';
  static const String colRecoveryCodeSalt = 'recovery_code_salt';
  static const String colTokenHash = 'token_hash';
  static const String colLastActiveAt = 'last_active_at';

  static const String colName = 'name';
  static const String colColorHex = 'color_hex';
  static const String colIconCode = 'icon_code';
  static const String colType = 'type';
  static const String colIsDefault = 'is_default';

  static const String colTitle = 'title';
  static const String colDescription = 'description';
  static const String colTaskDate = 'task_date';
  static const String colStartTime = 'start_time';
  static const String colEndTime = 'end_time';
  static const String colDeadline = 'deadline';
  static const String colPriority = 'priority';
  static const String colCategoryId = 'category_id';
  static const String colIsCompleted = 'is_completed';
  static const String colCompletedAt = 'completed_at';
  static const String colReminderEnabled = 'reminder_enabled';
  static const String colReminderOffsetMinutes = 'reminder_offset_minutes';
  static const String colReminderTime = 'reminder_time';
  static const String colRecurrenceType = 'recurrence_type';
  static const String colRecurrenceInterval = 'recurrence_interval';
  static const String colRecurrenceDays = 'recurrence_days';
  static const String colCreatedAt = 'created_at';
  static const String colUpdatedAt = 'updated_at';

  static const String colTaskId = 'task_id';
  static const String colTaskTitleSnapshot = 'task_title_snapshot';
  static const String colWasOnTime = 'was_on_time';

  static const String colContent = 'content';
  static const String colIsPinned = 'is_pinned';

  static const String colSessionType = 'session_type';
  static const String colDurationMinutes = 'duration_minutes';

  static const String colTagline = 'tagline';
  static const String colAvatarPath = 'avatar_path';

  static const String colThemeMode = 'theme_mode';
  static const String colAccentColorHex = 'accent_color_hex';
  static const String colFocusMinutes = 'focus_minutes';
  static const String colShortBreakMinutes = 'short_break_minutes';
  static const String colLongBreakMinutes = 'long_break_minutes';
  static const String colSessionsBeforeLongBreak = 'sessions_before_long_break';
  static const String colNotificationsEnabled = 'notifications_enabled';
  static const String colDefaultReminderOffset = 'default_reminder_offset';
}