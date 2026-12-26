import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color defaultAccent = Color(0xFF4F46E5);

  static const List<Color> accentPalette = [
    Color(0xFF4F46E5),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
  ];

  static const List<String> accentPaletteHex = [
    '#4F46E5',
    '#0EA5E9',
    '#10B981',
    '#F59E0B',
    '#EF4444',
    '#8B5CF6',
    '#EC4899',
    '#14B8A6',
  ];

  static const Color priorityHigh = Color(0xFFEF4444);
  static const Color priorityMedium = Color(0xFFF59E0B);
  static const Color priorityLow = Color(0xFF10B981);

  static const Color overdue = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color info = Color(0xFF2563EB);

  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF1F5F9);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color lightBorder = Color(0xFFE2E8F0);

  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF131C31);
  static const Color darkSurfaceVariant = Color(0xFF1E293B);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0xFF26334D);

  static const List<String> noteColorsHex = [
    '#FFFFFF',
    '#FEF3C7',
    '#DBEAFE',
    '#DCFCE7',
    '#FCE7F3',
    '#EDE9FE',
    '#FFEDD5',
  ];

  static Color priorityColor(int priority) {
    switch (priority) {
      case 3:
        return priorityHigh;
      case 2:
        return priorityMedium;
      case 1:
      default:
        return priorityLow;
    }
  }

  static Color fromHex(String? hexString, {Color fallback = defaultAccent}) {
    if (hexString == null || hexString.trim().isEmpty) return fallback;
    final buffer = StringBuffer();
    final cleaned = hexString.replaceFirst('#', '').trim();
    if (cleaned.length == 6) buffer.write('ff');
    if (cleaned.length == 6 || cleaned.length == 8) {
      buffer.write(cleaned);
      final parsed = int.tryParse(buffer.toString(), radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }

  static String toHex(Color color) {
    final r = (color.r * 255).round().toRadixString(16).padLeft(2, '0');
    final g = (color.g * 255).round().toRadixString(16).padLeft(2, '0');
    final b = (color.b * 255).round().toRadixString(16).padLeft(2, '0');
    return '#${r.toUpperCase()}${g.toUpperCase()}${b.toUpperCase()}';
  }
}