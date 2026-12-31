import '../core/constants/app_constants.dart';
import '../core/constants/db_constants.dart';

class AppSettingsModel {
  final int? id;
  final int? userId;
  final String themeMode;
  final String accentColorHex;
  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int sessionsBeforeLongBreak;
  final bool notificationsEnabled;
  final int defaultReminderOffset;

  const AppSettingsModel({
    this.id,
    this.userId,
    this.themeMode = AppConstants.themeSystem,
    this.accentColorHex = '#4F46E5',
    this.focusMinutes = AppConstants.defaultFocusMinutes,
    this.shortBreakMinutes = AppConstants.defaultShortBreakMinutes,
    this.longBreakMinutes = AppConstants.defaultLongBreakMinutes,
    this.sessionsBeforeLongBreak = AppConstants.defaultSessionsBeforeLongBreak,
    this.notificationsEnabled = true,
    this.defaultReminderOffset = AppConstants.defaultReminderOffsetMinutes,
  });

  factory AppSettingsModel.fromMap(Map<String, dynamic> map) {
    return AppSettingsModel(
      id: map[DbConstants.colId] as int?,
      userId: map[DbConstants.colUserId] as int?,
      themeMode: (map[DbConstants.colThemeMode] as String?) ??
          AppConstants.themeSystem,
      accentColorHex:
          (map[DbConstants.colAccentColorHex] as String?) ?? '#4F46E5',
      focusMinutes: map[DbConstants.colFocusMinutes] as int? ??
          AppConstants.defaultFocusMinutes,
      shortBreakMinutes: map[DbConstants.colShortBreakMinutes] as int? ??
          AppConstants.defaultShortBreakMinutes,
      longBreakMinutes: map[DbConstants.colLongBreakMinutes] as int? ??
          AppConstants.defaultLongBreakMinutes,
      sessionsBeforeLongBreak:
          map[DbConstants.colSessionsBeforeLongBreak] as int? ??
              AppConstants.defaultSessionsBeforeLongBreak,
      notificationsEnabled:
          (map[DbConstants.colNotificationsEnabled] as int? ?? 1) == 1,
      defaultReminderOffset:
          map[DbConstants.colDefaultReminderOffset] as int? ??
              AppConstants.defaultReminderOffsetMinutes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colId: id,
      DbConstants.colUserId: userId,
      DbConstants.colThemeMode: themeMode,
      DbConstants.colAccentColorHex: accentColorHex,
      DbConstants.colFocusMinutes: focusMinutes,
      DbConstants.colShortBreakMinutes: shortBreakMinutes,
      DbConstants.colLongBreakMinutes: longBreakMinutes,
      DbConstants.colSessionsBeforeLongBreak: sessionsBeforeLongBreak,
      DbConstants.colNotificationsEnabled: notificationsEnabled ? 1 : 0,
      DbConstants.colDefaultReminderOffset: defaultReminderOffset,
    };
  }

  AppSettingsModel copyWith({
    int? id,
    int? userId,
    String? themeMode,
    String? accentColorHex,
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? sessionsBeforeLongBreak,
    bool? notificationsEnabled,
    int? defaultReminderOffset,
  }) {
    return AppSettingsModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      themeMode: themeMode ?? this.themeMode,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
      longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
      sessionsBeforeLongBreak:
          sessionsBeforeLongBreak ?? this.sessionsBeforeLongBreak,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      defaultReminderOffset:
          defaultReminderOffset ?? this.defaultReminderOffset,
    );
  }
}