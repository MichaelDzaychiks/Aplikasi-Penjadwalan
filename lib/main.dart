import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'database/database_helper.dart';
import 'providers/note_provider.dart';
import 'providers/pomodoro_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/statistics_provider.dart';
import 'providers/task_provider.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;
  await NotificationService.instance.initialize();

  final settingsProvider = SettingsProvider();
  await settingsProvider.loadAll();

  final taskProvider = TaskProvider();
  await taskProvider.loadAll();

  final noteProvider = NoteProvider();
  await noteProvider.loadAll();

  final pomodoroProvider = PomodoroProvider();
  pomodoroProvider.syncFromSettings(settingsProvider.settings);
  await pomodoroProvider.loadTodaySessions();

  final statisticsProvider = StatisticsProvider();
  await statisticsProvider.loadStatistics();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settingsProvider),
        ChangeNotifierProvider<TaskProvider>.value(value: taskProvider),
        ChangeNotifierProvider<NoteProvider>.value(value: noteProvider),
        ChangeNotifierProvider<PomodoroProvider>.value(value: pomodoroProvider),
        ChangeNotifierProvider<StatisticsProvider>.value(value: statisticsProvider),
      ],
      child: const PriorixApp(),
    ),
  );
}v