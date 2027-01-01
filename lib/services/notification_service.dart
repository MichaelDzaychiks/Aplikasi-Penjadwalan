import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/task_model.dart';

class NotificationService {
  NotificationService._internal();

  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _taskChannelId = 'priorix_task_reminders';
  static const String _taskChannelName = 'Pengingat Tugas';
  static const String _taskChannelDesc =
      'Notifikasi pengingat jadwal dan deadline tugas';

  static const String _pomodoroChannelId = 'priorix_pomodoro_alerts';
  static const String _pomodoroChannelName = 'Timer Pomodoro';
  static const String _pomodoroChannelDesc =
      'Notifikasi selesai sesi fokus atau istirahat Pomodoro';

  // Ruang ID 32-bit terpisah agar ID tugas dan Pomodoro tidak pernah bentrok
  static const int maxTaskNotificationId = 1999999999;
  static const int pomodoroIdBase = 2000000000;
  static const int maxAndroidNotificationId = 2147483646;

  bool _initialized = false;
  int? _activeUserId;

  int? get activeUserId => _activeUserId;

  void setActiveUser(int? userId) {
    _activeUserId = userId;
  }

  int taskNotificationId(int taskId) {
    if (taskId <= 0 || taskId > maxTaskNotificationId) {
      throw ArgumentError.value(
        taskId,
        'taskId',
        'taskId berada di luar rentang ID notifikasi Android yang aman (1–$maxTaskNotificationId).',
      );
    }
    return taskId;
  }

  int pomodoroNotificationId(int userId) {
    final id = pomodoroIdBase + userId;
    if (userId <= 0 || id > maxAndroidNotificationId) {
      throw ArgumentError.value(
        userId,
        'userId',
        'userId berada di luar rentang ID notifikasi Pomodoro Android yang aman.',
      );
    }
    return id;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(initSettings);
    await requestPermissions();
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return true;
    final notifGranted =
        await androidPlugin.requestNotificationsPermission() ?? false;
    await androidPlugin.requestExactAlarmsPermission();
    return notifGranted;
  }

  Future<void> scheduleTaskReminder(TaskModel task) async {
    if (!_initialized) await initialize();
    if (task.id == null || task.userId == null) return;
    if (_activeUserId == null || task.userId != _activeUserId) return;

    final notifId = taskNotificationId(task.id!);
    await _plugin.cancel(notifId);

    if (!task.reminderEnabled || task.isCompleted || task.reminderTime == null) {
      return;
    }

    final scheduled = task.reminderTime!;
    if (!scheduled.isAfter(DateTime.now())) return;

    final tzDate = tz.TZDateTime.from(scheduled, tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _taskChannelId,
        _taskChannelName,
        channelDescription: _taskChannelDesc,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    final bodyText =
        task.description != null && task.description!.trim().isNotEmpty
            ? task.description!.trim()
            : 'Prioritas ${task.urgencyLabel} • Segera kerjakan tugas Anda.';
    final payload = 'u:${task.userId}|t:${task.id}';

    try {
      await _plugin.zonedSchedule(
        notifId,
        'Pengingat: ${task.title}',
        bodyText,
        tzDate,
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        notifId,
        'Pengingat: ${task.title}',
        bodyText,
        tzDate,
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> rescheduleTaskRemindersForUser({
    required int userId,
    required List<TaskModel> tasks,
    required bool notificationsEnabled,
  }) async {
    if (!_initialized) await initialize();
    if (_activeUserId != userId) return;

    await cancelAll();
    if (!notificationsEnabled) return;

    final now = DateTime.now();
    for (final task in tasks) {
      if (task.userId == userId &&
          task.id != null &&
          task.reminderEnabled &&
          !task.isCompleted &&
          task.reminderTime != null &&
          task.reminderTime!.isAfter(now)) {
        await scheduleTaskReminder(task);
      }
    }
  }

  Future<void> cancelTaskReminder(int taskId) async {
    if (!_initialized) await initialize();
    if (taskId <= 0 || taskId > maxTaskNotificationId) return;
    await _plugin.cancel(taskId);
  }

  Future<void> schedulePomodoroEnd({
    required int userId,
    required DateTime endTime,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await initialize();
    if (_activeUserId == null || userId != _activeUserId) return;

    final notifId = pomodoroNotificationId(userId);
    await _plugin.cancel(notifId);
    if (!endTime.isAfter(DateTime.now())) return;

    final tzDate = tz.TZDateTime.from(endTime, tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _pomodoroChannelId,
        _pomodoroChannelName,
        channelDescription: _pomodoroChannelDesc,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      ),
    );
    final payload = 'u:$userId|p:pomodoro';

    try {
      await _plugin.zonedSchedule(
        notifId,
        title,
        body,
        tzDate,
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        notifId,
        title,
        body,
        tzDate,
        details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> cancelPomodoroNotification({int? userId}) async {
    if (!_initialized) await initialize();
    final targetUserId = userId ?? _activeUserId;
    if (targetUserId == null ||
        targetUserId <= 0 ||
        pomodoroIdBase + targetUserId > maxAndroidNotificationId) {
      return;
    }
    await _plugin.cancel(pomodoroNotificationId(targetUserId));
  }

  Future<void> cancelAll() async {
    if (!_initialized) await initialize();
    await _plugin.cancelAll();
  }

  Future<void> cancelAllForLogout() async {
    _activeUserId = null;
    await cancelAll();
  }
}