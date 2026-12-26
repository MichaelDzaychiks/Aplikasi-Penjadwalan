import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static const List<String> _indonesianDays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _indonesianShortDays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _indonesianMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _indonesianShortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String toIsoDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static String toTime24(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }

  static String fullDate(DateTime date) {
    final dayName = _indonesianDays[date.weekday - 1];
    final monthName = _indonesianMonths[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

  static String shortDate(DateTime date) {
    final monthName = _indonesianShortMonths[date.month - 1];
    return '${date.day} $monthName ${date.year}';
  }

  static String dayAndShortDate(DateTime date) {
    final dayName = _indonesianShortDays[date.weekday - 1];
    final monthName = _indonesianShortMonths[date.month - 1];
    return '$dayName, ${date.day} $monthName';
  }

  static String monthYear(DateTime date) {
    final monthName = _indonesianMonths[date.month - 1];
    return '$monthName ${date.year}';
  }

  static String dateTimeShort(DateTime date) {
    return '${shortDate(date)} • ${toTime24(date)}';
  }

  static String shortDayName(int weekday) {
    if (weekday < 1 || weekday > 7) return '';
    return _indonesianShortDays[weekday - 1];
  }

  static String greetingByTime([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static String relativeDeadline(DateTime deadline, [DateTime? now]) {
    final current = now ?? DateTime.now();
    final diff = deadline.difference(current);

    if (diff.isNegative) {
      final overdue = diff.abs();
      if (overdue.inMinutes < 60) {
        return 'Terlambat ${overdue.inMinutes} mnt';
      }
      if (overdue.inHours < 24) {
        return 'Terlambat ${overdue.inHours} jam';
      }
      return 'Terlambat ${overdue.inDays} hari';
    }

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit lagi';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} jam lagi';
    }
    if (diff.inDays == 1) {
      return 'Besok • ${toTime24(deadline)}';
    }
    if (diff.inDays <= 7) {
      return '${diff.inDays} hari lagi';
    }
    return dateTimeShort(deadline);
  }

  static String formatDurationClock(int totalSeconds) {
    final clamped = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (clamped ~/ 60).toString().padLeft(2, '0');
    final seconds = (clamped % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}