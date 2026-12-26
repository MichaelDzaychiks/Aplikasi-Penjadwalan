import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../models/app_settings_model.dart';
import '../models/user_profile_model.dart';
import '../repositories/settings_repository.dart';
import '../services/image_storage_service.dart';
import '../services/notification_service.dart';
import 'package:image_picker/image_picker.dart';

class SettingsProvider extends ChangeNotifier {
  final SettingsRepository _repository = SettingsRepository();

  UserProfileModel _profile = UserProfileModel(
    name: 'Pengguna',
    tagline: 'Fokus dan produktif setiap hari',
    updatedAt: DateTime.now(),
  );
  AppSettingsModel _settings = const AppSettingsModel();
  bool _isLoading = false;

  UserProfileModel get profile => _profile;
  AppSettingsModel get settings => _settings;
  bool get isLoading => _isLoading;

  Color get accentColor => AppColors.fromHex(_settings.accentColorHex);

  ThemeMode get flutterThemeMode {
    switch (_settings.themeMode) {
      case AppConstants.themeLight:
        return ThemeMode.light;
      case AppConstants.themeDark:
        return ThemeMode.dark;
      case AppConstants.themeSystem:
      default:
        return ThemeMode.system;
    }
  }

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();
    _profile = await _repository.getUserProfile();
    _settings = await _repository.getAppSettings();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    required String tagline,
  }) async {
    _profile = _profile.copyWith(
      name: name.trim().isEmpty ? 'Pengguna' : name.trim(),
      tagline: tagline.trim(),
      updatedAt: DateTime.now(),
    );
    await _repository.updateUserProfile(_profile);
    notifyListeners();
  }

  Future<void> updateAvatar(ImageSource source) async {
    final newPath = await ImageStorageService.pickAndSaveAvatar(source);
    if (newPath == null) return;
    final oldPath = _profile.avatarPath;
    _profile = _profile.copyWith(
      avatarPath: newPath,
      updatedAt: DateTime.now(),
    );
    await _repository.updateUserProfile(_profile);
    await ImageStorageService.deleteOldAvatar(oldPath);
    notifyListeners();
  }

  Future<void> removeAvatar() async {
    final oldPath = _profile.avatarPath;
    _profile = _profile.copyWith(
      clearAvatarPath: true,
      updatedAt: DateTime.now(),
    );
    await _repository.updateUserProfile(_profile);
    await ImageStorageService.deleteOldAvatar(oldPath);
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    await _repository.updateAppSettings(_settings);
    notifyListeners();
  }

  Future<void> setAccentColor(String colorHex) async {
    _settings = _settings.copyWith(accentColorHex: colorHex);
    await _repository.updateAppSettings(_settings);
    notifyListeners();
  }

  Future<void> updatePomodoroDurations({
    required int focusMinutes,
    required int shortBreakMinutes,
    required int longBreakMinutes,
    required int sessionsBeforeLongBreak,
  }) async {
    _settings = _settings.copyWith(
      focusMinutes: focusMinutes.clamp(1, 120),
      shortBreakMinutes: shortBreakMinutes.clamp(1, 60),
      longBreakMinutes: longBreakMinutes.clamp(1, 60),
      sessionsBeforeLongBreak: sessionsBeforeLongBreak.clamp(1, 10),
    );
    await _repository.updateAppSettings(_settings);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _settings = _settings.copyWith(notificationsEnabled: enabled);
    await _repository.updateAppSettings(_settings);
    if (!enabled) {
      await NotificationService.instance.cancelAll();
    } else {
      await NotificationService.instance.requestPermissions();
    }
    notifyListeners();
  }

  Future<void> setDefaultReminderOffset(int minutes) async {
    _settings = _settings.copyWith(defaultReminderOffset: minutes);
    await _repository.updateAppSettings(_settings);
    notifyListeners();
  }
}