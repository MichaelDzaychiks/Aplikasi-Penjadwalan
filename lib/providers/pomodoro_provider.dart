import 'dart:async';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../models/app_settings_model.dart';
import '../models/pomodoro_session_model.dart';
import '../models/task_model.dart';
import '../repositories/pomodoro_repository.dart';
import '../services/notification_service.dart';

class PomodoroProvider extends ChangeNotifier {
  final PomodoroRepository _repository = PomodoroRepository();

  int? _currentUserId;
  int _focusMinutes = AppConstants.defaultFocusMinutes;
  int _shortBreakMinutes = AppConstants.defaultShortBreakMinutes;
  int _longBreakMinutes = AppConstants.defaultLongBreakMinutes;
  int _sessionsBeforeLongBreak = AppConstants.defaultSessionsBeforeLongBreak;

  String _currentSessionType = AppConstants.sessionFocus;
  int _completedFocusCount = 0;
  int _todayCompletedFocusCount = 0;
  int _todayFocusMinutes = 0;

  int _remainingSeconds = AppConstants.defaultFocusMinutes * 60;
  int _totalSeconds = AppConstants.defaultFocusMinutes * 60;
  bool _isRunning = false;
  DateTime? _targetEndTime;
  Timer? _ticker;
  TaskModel? _activeTask;
  List<PomodoroSessionModel> _todaySessions = [];

  int? get currentUserId => _currentUserId;
  int get focusMinutes => _focusMinutes;
  int get shortBreakMinutes => _shortBreakMinutes;
  int get longBreakMinutes => _longBreakMinutes;
  int get sessionsBeforeLongBreak => _sessionsBeforeLongBreak;

  String get currentSessionType => _currentSessionType;
  int get completedFocusCount => _completedFocusCount;
  int get todayCompletedFocusCount => _todayCompletedFocusCount;
  int get todayFocusMinutes => _todayFocusMinutes;
  int get remainingSeconds => _remainingSeconds;
  int get totalSeconds => _totalSeconds;
  bool get isRunning => _isRunning;
  TaskModel? get activeTask => _activeTask;
  List<PomodoroSessionModel> get todaySessions => _todaySessions;

  double get progress {
    if (_totalSeconds <= 0) return 0;
    return 1.0 - (_remainingSeconds / _totalSeconds).clamp(0.0, 1.0);
  }

  String get sessionLabel {
    switch (_currentSessionType) {
      case AppConstants.sessionShortBreak:
        return 'Istirahat Pendek';
      case AppConstants.sessionLongBreak:
        return 'Istirahat Panjang';
      case AppConstants.sessionFocus:
      default:
        return 'Sesi Fokus';
    }
  }

  Future<void> loadForUser(
    int userId, {
    required AppSettingsModel settings,
  }) async {
    _stopTicker();
    _currentUserId = userId;
    _isRunning = false;
    _targetEndTime = null;
    _activeTask = null;
    _completedFocusCount = 0;
    _currentSessionType = AppConstants.sessionFocus;

    _focusMinutes = settings.focusMinutes;
    _shortBreakMinutes = settings.shortBreakMinutes;
    _longBreakMinutes = settings.longBreakMinutes;
    _sessionsBeforeLongBreak = settings.sessionsBeforeLongBreak;
    _totalSeconds = _focusMinutes * 60;
    _remainingSeconds = _totalSeconds;

    await loadTodaySessions();
  }

  void clearState() {
    _stopTicker();
    _currentUserId = null;
    _isRunning = false;
    _targetEndTime = null;
    _activeTask = null;
    _completedFocusCount = 0;
    _todayCompletedFocusCount = 0;
    _todayFocusMinutes = 0;
    _todaySessions = [];
    _currentSessionType = AppConstants.sessionFocus;
    _focusMinutes = AppConstants.defaultFocusMinutes;
    _shortBreakMinutes = AppConstants.defaultShortBreakMinutes;
    _longBreakMinutes = AppConstants.defaultLongBreakMinutes;
    _sessionsBeforeLongBreak = AppConstants.defaultSessionsBeforeLongBreak;
    _totalSeconds = _focusMinutes * 60;
    _remainingSeconds = _totalSeconds;
    notifyListeners();
  }

  void syncFromSettings(AppSettingsModel settings) {
    _focusMinutes = settings.focusMinutes;
    _shortBreakMinutes = settings.shortBreakMinutes;
    _longBreakMinutes = settings.longBreakMinutes;
    _sessionsBeforeLongBreak = settings.sessionsBeforeLongBreak;

    if (!_isRunning && _targetEndTime == null) {
      _totalSeconds = _durationForType(_currentSessionType) * 60;
      _remainingSeconds = _totalSeconds;
    }
    notifyListeners();
  }

  Future<void> loadTodaySessions() async {
    final userId = _currentUserId;
    if (userId == null) return;

    final sessions =
        await _repository.getSessionsForDate(userId, DateTime.now());
    if (_currentUserId != userId) return;

    _todaySessions = sessions;
    final focusList = _todaySessions
        .where(
          (s) => s.sessionType == AppConstants.sessionFocus && s.isCompleted,
        )
        .toList();
    _todayCompletedFocusCount = focusList.length;
    _todayFocusMinutes =
        focusList.fold<int>(0, (sum, item) => sum + item.durationMinutes);
    notifyListeners();
  }

  void selectTask(TaskModel? task) {
    if (task != null &&
        _currentUserId != null &&
        task.userId != null &&
        task.userId != _currentUserId) {
      return;
    }
    _activeTask = task;
    notifyListeners();
  }

  void switchSessionType(String type) {
    _stopTicker();
    NotificationService.instance
        .cancelPomodoroNotification(userId: _currentUserId);
    _isRunning = false;
    _targetEndTime = null;
    _currentSessionType = type;
    _totalSeconds = _durationForType(type) * 60;
    _remainingSeconds = _totalSeconds;
    notifyListeners();
  }

  Future<void> start({bool notificationsAllowed = true}) async {
    final userId = _currentUserId;
    if (userId == null || _isRunning) return;

    if (_remainingSeconds <= 0) {
      _totalSeconds = _durationForType(_currentSessionType) * 60;
      _remainingSeconds = _totalSeconds;
    }

    _targetEndTime = DateTime.now().add(Duration(seconds: _remainingSeconds));
    _isRunning = true;

    if (notificationsAllowed && _targetEndTime != null) {
      final title = _currentSessionType == AppConstants.sessionFocus
          ? 'Sesi Fokus Selesai!'
          : 'Waktu Istirahat Selesai!';
      final body = _currentSessionType == AppConstants.sessionFocus
          ? 'Kerja bagus! Saatnya mengambil waktu istirahat sejenak.'
          : 'Ayo kembali fokus menyelesaikan tugas prioritas Anda.';

      await NotificationService.instance.schedulePomodoroEnd(
        userId: userId,
        endTime: _targetEndTime!,
        title: title,
        body: body,
      );
    }

    _startTicker();
    notifyListeners();
  }

  Future<void> pause() async {
    if (!_isRunning) return;
    _recalculateRemaining();
    _stopTicker();
    _isRunning = false;
    _targetEndTime = null;
    await NotificationService.instance
        .cancelPomodoroNotification(userId: _currentUserId);
    notifyListeners();
  }

  Future<void> reset() async {
    _stopTicker();
    _isRunning = false;
    _targetEndTime = null;
    _totalSeconds = _durationForType(_currentSessionType) * 60;
    _remainingSeconds = _totalSeconds;
    await NotificationService.instance
        .cancelPomodoroNotification(userId: _currentUserId);
    notifyListeners();
  }

  Future<void> syncWithWallClock() async {
    if (!_isRunning || _targetEndTime == null || _currentUserId == null) return;
    _recalculateRemaining();
    if (_remainingSeconds <= 0) {
      await _completeCurrentSession();
    } else {
      notifyListeners();
    }
  }

  void _startTicker() {
    _stopTicker();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      _recalculateRemaining();
      if (_remainingSeconds <= 0) {
        await _completeCurrentSession();
      } else {
        notifyListeners();
      }
    });
  }

  void _recalculateRemaining() {
    if (_targetEndTime == null) return;
    final diff = _targetEndTime!.difference(DateTime.now()).inSeconds;
    _remainingSeconds = diff > 0 ? diff : 0;
  }

  Future<void> _completeCurrentSession() async {
    final userId = _currentUserId;
    _stopTicker();
    _isRunning = false;
    _targetEndTime = null;
    _remainingSeconds = 0;

    if (userId == null) return;

    final finishedType = _currentSessionType;
    final duration = _durationForType(finishedType);

    await _repository.insertSession(
      userId,
      PomodoroSessionModel(
        userId: userId,
        taskId: _activeTask?.id,
        sessionType: finishedType,
        durationMinutes: duration,
        completedAt: DateTime.now(),
        isCompleted: true,
      ),
    );

    if (_currentUserId != userId) return;

    if (finishedType == AppConstants.sessionFocus) {
      _completedFocusCount++;
      if (_completedFocusCount % _sessionsBeforeLongBreak == 0) {
        _currentSessionType = AppConstants.sessionLongBreak;
      } else {
        _currentSessionType = AppConstants.sessionShortBreak;
      }
    } else {
      _currentSessionType = AppConstants.sessionFocus;
    }

    _totalSeconds = _durationForType(_currentSessionType) * 60;
    _remainingSeconds = _totalSeconds;
    await loadTodaySessions();
    notifyListeners();
  }

  int _durationForType(String type) {
    switch (type) {
      case AppConstants.sessionShortBreak:
        return _shortBreakMinutes;
      case AppConstants.sessionLongBreak:
        return _longBreakMinutes;
      case AppConstants.sessionFocus:
      default:
        return _focusMinutes;
    }
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}