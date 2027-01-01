import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../services/notification_service.dart';
import '../services/session_storage_service.dart';
import 'note_provider.dart';
import 'pomodoro_provider.dart';
import 'settings_provider.dart';
import 'statistics_provider.dart';
import 'task_provider.dart';

enum AuthStatus {
  unknown,
  unauthenticated,
  authenticated,
}

class AuthProvider extends ChangeNotifier {
  final SettingsProvider _settingsProvider;
  final TaskProvider _taskProvider;
  final NoteProvider _noteProvider;
  final PomodoroProvider _pomodoroProvider;
  final StatisticsProvider _statisticsProvider;

  final AuthRepository _authRepository = AuthRepository.instance;
  final SessionStorageService _sessionStorage = SessionStorageService.instance;

  AuthProvider({
    required SettingsProvider settingsProvider,
    required TaskProvider taskProvider,
    required NoteProvider noteProvider,
    required PomodoroProvider pomodoroProvider,
    required StatisticsProvider statisticsProvider,
  })  : _settingsProvider = settingsProvider,
        _taskProvider = taskProvider,
        _noteProvider = noteProvider,
        _pomodoroProvider = pomodoroProvider,
        _statisticsProvider = statisticsProvider;

  AuthStatus _status = AuthStatus.unknown;
  UserModel? _currentUser;
  bool _isBusy = false;
  bool _pendingRecoveryConfirmation = false;
  bool _hasUnclaimedLegacyData = false;
  String? _lastIdentifier;
  List<String> _recentIdentifiers = const [];
  String? _errorMessage;

  AuthStatus get status => _status;
  UserModel? get currentUser => _currentUser;
  int? get currentUserId => _currentUser?.id;
  bool get isBusy => _isBusy;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _currentUser?.id != null;
  bool get needsRecoveryConfirmation => _pendingRecoveryConfirmation;
  bool get canEnterMainApp => isAuthenticated && !_pendingRecoveryConfirmation;
  bool get hasUnclaimedLegacyData => _hasUnclaimedLegacyData;
  String? get lastIdentifier => _lastIdentifier;
  List<String> get recentIdentifiers => List.unmodifiable(_recentIdentifiers);
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> initializeAndRestoreSession() async {
    _errorMessage = null;
    try {
      await _refreshLoginHints();
      _hasUnclaimedLegacyData =
          await _authRepository.shouldOfferLegacyDataClaim();

      final savedToken = await _sessionStorage.readSessionToken();
      if (savedToken == null) {
        await _resetToUnauthenticated();
        return;
      }

      final user = await _authRepository.findUserBySessionToken(savedToken);
      if (user == null || user.id == null) {
        await _sessionStorage.clearSessionToken();
        await _resetToUnauthenticated();
        return;
      }

      await _activateUserSession(user);
      _pendingRecoveryConfirmation = false;
      _status = AuthStatus.authenticated;
      notifyListeners();
    } catch (_) {
      await _sessionStorage.clearSessionToken();
      await _resetToUnauthenticated();
    }
  }

  Future<void> refreshLegacyClaimStatus() async {
    try {
      _hasUnclaimedLegacyData =
          await _authRepository.shouldOfferLegacyDataClaim();
      notifyListeners();
    } catch (_) {}
  }

  Future<AuthRegisterResult?> register({
    required String username,
    required String email,
    required String password,
    String? avatarPath,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    String? createdSessionToken;
    try {
      final result = await _authRepository.register(
        username: username,
        email: email,
        password: password,
        avatarPath: avatarPath,
      );

      final user = result.user;
      if (user.id == null) {
        throw const AuthException('Data akun baru tidak valid.');
      }

      createdSessionToken = result.sessionToken;
      await _sessionStorage.saveSessionToken(result.sessionToken);
      await _sessionStorage.rememberLoginIdentifier(user.username);
      await _refreshLoginHints();

      await _activateUserSession(user);

      _hasUnclaimedLegacyData = false;
      _pendingRecoveryConfirmation = true;
      _status = AuthStatus.authenticated;
      return result;
    } on AuthException catch (e) {
      if (createdSessionToken != null) {
        await _rollbackFailedActivation(createdSessionToken);
      }
      _errorMessage = e.message;
      return null;
    } catch (_) {
      if (createdSessionToken != null) {
        await _rollbackFailedActivation(createdSessionToken);
      }
      _errorMessage =
          'Terjadi kesalahan saat membuat akun lokal. Silakan coba lagi.';
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void confirmRecoveryCodeSaved() {
    if (_pendingRecoveryConfirmation) {
      _pendingRecoveryConfirmation = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    String? createdSessionToken;
    try {
      final result = await _authRepository.login(
        identifier: identifier,
        password: password,
      );

      final user = result.user;
      if (user.id == null) {
        throw const AuthException('Data akun tidak valid.');
      }

      createdSessionToken = result.sessionToken;
      await _sessionStorage.saveSessionToken(result.sessionToken);
      await _sessionStorage.rememberLoginIdentifier(identifier.trim());
      await _refreshLoginHints();

      await _activateUserSession(user);

      _pendingRecoveryConfirmation = false;
      _status = AuthStatus.authenticated;
      return true;
    } on AuthException catch (e) {
      if (createdSessionToken != null) {
        await _rollbackFailedActivation(createdSessionToken);
      }
      _errorMessage = e.message;
      return false;
    } catch (_) {
      if (createdSessionToken != null) {
        await _rollbackFailedActivation(createdSessionToken);
      }
      _errorMessage =
          'Gagal masuk ke akun lokal. Silakan periksa data dan coba lagi.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<String?> resetPasswordWithRecoveryCode({
    required String identifier,
    required String recoveryCode,
    required String newPassword,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final newRecoveryCode =
          await _authRepository.resetPasswordWithRecoveryCode(
        identifier: identifier,
        recoveryCode: recoveryCode,
        newPassword: newPassword,
      );
      await _sessionStorage.rememberLoginIdentifier(identifier.trim());
      await _refreshLoginHints();
      return newRecoveryCode;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal mengatur ulang password. Silakan coba lagi.';
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final token = await _sessionStorage.readSessionToken();
      if (token != null) {
        await _authRepository.revokeSessionByToken(token);
      }
    } catch (_) {
      // Tetap lanjutkan pembersihan sesi lokal meski penghapusan DB terkendala
    } finally {
      await _sessionStorage.clearSessionToken();
      await NotificationService.instance.cancelAllForLogout();
      _clearAllUserProviders();
      await _refreshLoginHints();
      _hasUnclaimedLegacyData =
          await _authRepository.shouldOfferLegacyDataClaim();
      _currentUser = null;
      _pendingRecoveryConfirmation = false;
      _status = AuthStatus.unauthenticated;
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _activateUserSession(UserModel user) async {
    final userId = user.id!;
    _clearAllUserProviders();
    NotificationService.instance.setActiveUser(userId);

    await _settingsProvider.loadForUser(
      userId,
      fallbackName: user.username,
    );
    await _taskProvider.loadForUser(
      userId,
      notificationsAllowed: _settingsProvider.settings.notificationsEnabled,
    );
    await _noteProvider.loadForUser(userId);
    await _pomodoroProvider.loadForUser(
      userId,
      settings: _settingsProvider.settings,
    );
    await _statisticsProvider.loadForUser(userId);

    _currentUser = user;
  }

  Future<void> _rollbackFailedActivation(String token) async {
    try {
      await _authRepository.revokeSessionByToken(token);
    } catch (_) {}
    await _sessionStorage.clearSessionToken();
    await NotificationService.instance.cancelAllForLogout();
    _clearAllUserProviders();
    _currentUser = null;
    _pendingRecoveryConfirmation = false;
    _status = AuthStatus.unauthenticated;
  }

  Future<void> _resetToUnauthenticated() async {
    await NotificationService.instance.cancelAllForLogout();
    _clearAllUserProviders();
    _currentUser = null;
    _pendingRecoveryConfirmation = false;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void _clearAllUserProviders() {
    _pomodoroProvider.clearState();
    _taskProvider.clearState();
    _noteProvider.clearState();
    _statisticsProvider.clearState();
    _settingsProvider.clearState();
  }

  Future<void> _refreshLoginHints() async {
    _lastIdentifier = await _sessionStorage.getLastIdentifier();
    _recentIdentifiers = await _sessionStorage.getRecentIdentifiers();
  }
}