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

  static const int pomodoroNotificationId = 990001;

  bool _initialized = false;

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
    if (task.id == null) return;
    await cancelTaskReminder(task.id!);

    if (!task.reminderEnabled || task.isCompleted || task.reminderTime == null) {
      return;
    }

    final scheduled = task.reminderTime!;
    if (scheduled.isBefore(DateTime.now())) return;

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

    final bodyText = task.description != null && task.description!.trim().isNotEmpty
        ? task.description!.trim()
        : 'Prioritas ${task.urgencyLabel} • Segera kerjakan tugas Anda.';

    try {
      await _plugin.zonedSchedule(
        task.id!,
        'Pengingat: ${task.title}',
        bodyText,
        tzDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        task.id!,
        'Pengingat: ${task.title}',
        bodyText,
        tzDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> cancelTaskReminder(int taskId) async {
    if (!_initialized) await initialize();
    await _plugin.cancel(taskId);
  }

  Future<void> schedulePomodoroEnd({
    required DateTime endTime,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await initialize();
    await cancelPomodoroNotification();
    if (endTime.isBefore(DateTime.now())) return;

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

    try {
      await _plugin.zonedSchedule(
        pomodoroNotificationId,
        title,
        body,
        tzDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        pomodoroNotificationId,
        title,
        body,
        tzDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> cancelPomodoroNotification() async {
    if (!_initialized) await initialize();
    await _plugin.cancel(pomodoroNotificationId);
  }

  Future<void> cancelAll() async {
    if (!_initialized) await initialize();
    await _plugin.cancelAll();
  }
}