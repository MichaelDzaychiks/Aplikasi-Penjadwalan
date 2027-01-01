import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../models/app_settings_model.dart';
import '../models/user_profile_model.dart';
import '../repositories/settings_repository.dart';
import '../services/image_storage_service.dart';
import '../services/notification_service.dart';

class SettingsProvider extends ChangeNotifier {
  final SettingsRepository _repository = SettingsRepository();

  int? _currentUserId;
  UserProfileModel _profile = UserProfileModel(
    name: 'Pengguna',
    tagline: 'Fokus dan produktif setiap hari',
    updatedAt: DateTime.now(),
  );
  AppSettingsModel _settings = const AppSettingsModel();
  bool _isLoading = false;

  int? get currentUserId => _currentUserId;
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

  Future<void> loadForUser(
    int userId, {
    String fallbackName = 'Pengguna',
  }) async {
    _currentUserId = userId;
    _isLoading = true;
    notifyListeners();

    final loadedProfile = await _repository.getProfile(
      userId,
      fallbackName: fallbackName,
    );
    final loadedSettings = await _repository.getSettings(userId);

    if (_currentUserId != userId) return;

    _profile = loadedProfile;
    _settings = loadedSettings;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadAll() async {
    final userId = _currentUserId;
    if (userId == null) return;
    await loadForUser(userId, fallbackName: _profile.name);
  }

  void clearState() {
    _currentUserId = null;
    _profile = UserProfileModel(
      name: 'Pengguna',
      tagline: 'Fokus dan produktif setiap hari',
      updatedAt: DateTime.now(),
    );
    _settings = const AppSettingsModel();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    required String tagline,
  }) async {
    final userId = _currentUserId;
    if (userId == null) return;

    _profile = _profile.copyWith(
      userId: userId,
      name: name.trim().isEmpty ? 'Pengguna' : name.trim(),
      tagline: tagline.trim(),
      updatedAt: DateTime.now(),
    );
    await _repository.saveProfile(userId, _profile);
    notifyListeners();
  }

  Future<void> updateAvatar(ImageSource source) async {
    final userId = _currentUserId;
    if (userId == null) return;

    final newPath = await ImageStorageService.pickAndSaveAvatar(source);
    if (newPath == null || _currentUserId != userId) return;

    final oldPath = _profile.avatarPath;
    _profile = _profile.copyWith(
      userId: userId,
      avatarPath: newPath,
      updatedAt: DateTime.now(),
    );
    await _repository.saveProfile(userId, _profile);
    await ImageStorageService.deleteOldAvatar(oldPath);
    notifyListeners();
  }

  Future<void> removeAvatar() async {
    final userId = _currentUserId;
    if (userId == null) return;

    final oldPath = _profile.avatarPath;
    _profile = _profile.copyWith(
      userId: userId,
      clearAvatarPath: true,
      updatedAt: DateTime.now(),
    );
    await _repository.saveProfile(userId, _profile);
    await ImageStorageService.deleteOldAvatar(oldPath);
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    final userId = _currentUserId;
    if (userId == null) return;

    _settings = _settings.copyWith(userId: userId, themeMode: mode);
    await _repository.saveSettings(userId, _settings);
    notifyListeners();
  }

  Future<void> setAccentColor(String colorHex) async {
    final userId = _currentUserId;
    if (userId == null) return;

    _settings = _settings.copyWith(userId: userId, accentColorHex: colorHex);
    await _repository.saveSettings(userId, _settings);
    notifyListeners();
  }

  Future<void> updatePomodoroDurations({
    required int focusMinutes,
    required int shortBreakMinutes,
    required int longBreakMinutes,
    required int sessionsBeforeLongBreak,
  }) async {
    final userId = _currentUserId;
    if (userId == null) return;

    _settings = _settings.copyWith(
      userId: userId,
      focusMinutes: focusMinutes.clamp(1, 120),
      shortBreakMinutes: shortBreakMinutes.clamp(1, 60),
      longBreakMinutes: longBreakMinutes.clamp(1, 60),
      sessionsBeforeLongBreak: sessionsBeforeLongBreak.clamp(1, 10),
    );
    await _repository.saveSettings(userId, _settings);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final userId = _currentUserId;
    if (userId == null) return;

    _settings = _settings.copyWith(
      userId: userId,
      notificationsEnabled: enabled,
    );
    await _repository.saveSettings(userId, _settings);
    if (!enabled) {
      await NotificationService.instance.cancelAll();
    } else {
      await NotificationService.instance.requestPermissions();
    }
    notifyListeners();
  }

  Future<void> setDefaultReminderOffset(int minutes) async {
    final userId = _currentUserId;
    if (userId == null) return;

    _settings = _settings.copyWith(
      userId: userId,
      defaultReminderOffset: minutes,
    );
    await _repository.saveSettings(userId, _settings);
    notifyListeners();
  }
}