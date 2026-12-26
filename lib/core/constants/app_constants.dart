class AppConstants {
  AppConstants._();

  static const String appName = 'Priorix';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'Penjadwalan & Pengingat Berbasis Prioritas Dinamis';
  static const String developerTeam = 'Kelompok 1 — IF3B (Nathaniel Dwi Yedo & Michael Chan)';
  static const String universityName = 'Universitas Multi Data Palembang';

  static const int priorityHigh = 3;
  static const int priorityMedium = 2;
  static const int priorityLow = 1;

  static const String recurrenceNone = 'none';
  static const String recurrenceDaily = 'daily';
  static const String recurrenceWeekly = 'weekly';
  static const String recurrenceMonthly = 'monthly';
  static const String recurrenceCustomDays = 'custom_days';

  static const String sessionFocus = 'focus';
  static const String sessionShortBreak = 'short_break';
  static const String sessionLongBreak = 'long_break';

  static const String themeLight = 'light';
  static const String themeDark = 'dark';
  static const String themeSystem = 'system';

  static const int defaultFocusMinutes = 25;
  static const int defaultShortBreakMinutes = 5;
  static const int defaultLongBreakMinutes = 15;
  static const int defaultSessionsBeforeLongBreak = 4;
  static const int defaultReminderOffsetMinutes = 15;

  static const List<int> reminderOffsets = [0, 5, 15, 30, 60, 1440];

  static String priorityLabel(int priority) {
    switch (priority) {
      case priorityHigh:
        return 'High';
      case priorityMedium:
        return 'Medium';
      case priorityLow:
      default:
        return 'Low';
    }
  }

  static String recurrenceLabel(String type) {
    switch (type) {
      case recurrenceDaily:
        return 'Setiap Hari';
      case recurrenceWeekly:
        return 'Setiap Minggu';
      case recurrenceMonthly:
        return 'Setiap Bulan';
      case recurrenceCustomDays:
        return 'Hari Tertentu';
      case recurrenceNone:
      default:
        return 'Tidak Berulang';
    }
  }

  static String reminderOffsetLabel(int minutes) {
    if (minutes <= 0) return 'Tepat waktu';
    if (minutes < 60) return '$minutes menit sebelumnya';
    if (minutes == 60) return '1 jam sebelumnya';
    if (minutes < 1440) return '${minutes ~/ 60} jam sebelumnya';
    if (minutes == 1440) return '1 hari sebelumnya';
    return '${minutes ~/ 1440} hari sebelumnya';
  }
}