import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/pomodoro_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/statistics_provider.dart';
import '../statistics/statistics_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingsProvider = context.watch<SettingsProvider>();
    final statsProvider = context.watch<StatisticsProvider>();
    final profile = settingsProvider.profile;
    final settings = settingsProvider.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _showAvatarOptions(context),
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: theme.colorScheme.primary
                              .withValues(alpha: 0.16),
                          backgroundImage: profile.avatarPath != null &&
                                  File(profile.avatarPath!).existsSync()
                              ? FileImage(File(profile.avatarPath!))
                              : null,
                          child: profile.avatarPath == null ||
                                  !File(profile.avatarPath!).existsSync()
                              ? Text(
                                  profile.name.isNotEmpty
                                      ? profile.name[0].toUpperCase()
                                      : 'P',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.primary,
                                  ),
                                )
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          profile.tagline,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.textTheme.bodySmall?.color
                                ?.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _showEditProfileDialog(context),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.bar_chart_rounded,
                color: theme.colorScheme.primary,
              ),
              title: const Text(
                'Statistik Produktivitas',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${statsProvider.completedTasks} dari ${statsProvider.totalTasks} tugas selesai • ${statsProvider.totalFocusMinutes} mnt fokus',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StatisticsScreen()),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Tampilan & Tema',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: AppConstants.themeLight,
                        label: Text('Terang'),
                        icon: Icon(Icons.light_mode_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: AppConstants.themeDark,
                        label: Text('Gelap'),
                        icon: Icon(Icons.dark_mode_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: AppConstants.themeSystem,
                        label: Text('Sistem'),
                        icon: Icon(Icons.brightness_auto_outlined, size: 16),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (selection) {
                      settingsProvider.setThemeMode(selection.first);
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Warna Aksen',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: AppColors.accentPaletteHex.map((hex) {
                      final color = AppColors.fromHex(hex);
                      final selected = settings.accentColorHex.toUpperCase() ==
                          hex.toUpperCase();
                      return GestureDetector(
                        onTap: () => settingsProvider.setAccentColor(hex),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? theme.colorScheme.onSurface
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Preferensi Produktivitas',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Notifikasi Pengingat'),
                  subtitle: const Text('Jadwalkan pengingat lokal untuk tugas'),
                  value: settings.notificationsEnabled,
                  onChanged: (val) =>
                      settingsProvider.setNotificationsEnabled(val),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.alarm_rounded),
                  title: const Text('Pengingat Default'),
                  subtitle: Text(
                    AppConstants.reminderOffsetLabel(
                      settings.defaultReminderOffset,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showReminderOffsetDialog(context),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('Durasi Pomodoro'),
                  subtitle: Text(
                    'Fokus ${settings.focusMinutes}m • Pendek ${settings.shortBreakMinutes}m • Panjang ${settings.longBreakMinutes}m',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showPomodoroSettingsDialog(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Tentang Aplikasi',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: const [
                ListTile(
                  leading: Icon(Icons.apps_rounded),
                  title: Text(AppConstants.appName),
                  subtitle: Text(AppConstants.appTagline),
                  trailing: Text('v${AppConstants.appVersion}'),
                ),
                Divider(),
                ListTile(
                  leading: Icon(Icons.school_outlined),
                  title: Text(AppConstants.universityName),
                  subtitle: Text(AppConstants.developerTeam),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAvatarOptions(BuildContext context) {
    final settingsProvider = context.read<SettingsProvider>();
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(ctx);
                settingsProvider.updateAvatar(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil Foto Kamera'),
              onTap: () {
                Navigator.pop(ctx);
                settingsProvider.updateAvatar(ImageSource.camera);
              },
            ),
            if (settingsProvider.profile.avatarPath != null)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.overdue,
                ),
                title: const Text(
                  'Hapus Foto Profil',
                  style: TextStyle(color: AppColors.overdue),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  settingsProvider.removeAvatar();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context) {
    final settingsProvider = context.read<SettingsProvider>();
    final nameController =
        TextEditingController(text: settingsProvider.profile.name);
    final taglineController =
        TextEditingController(text: settingsProvider.profile.tagline);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Nama Pengguna'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: taglineController,
              decoration: const InputDecoration(labelText: 'Bio / Tagline'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              await settingsProvider.updateProfile(
                name: nameController.text,
                tagline: taglineController.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showReminderOffsetDialog(BuildContext context) {
    final settingsProvider = context.read<SettingsProvider>();
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Pengingat Default'),
        children: AppConstants.reminderOffsets.map((offset) {
          return SimpleDialogOption(
            onPressed: () {
              settingsProvider.setDefaultReminderOffset(offset);
              Navigator.pop(ctx);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(AppConstants.reminderOffsetLabel(offset)),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showPomodoroSettingsDialog(BuildContext context) {
    final settingsProv = context.read<SettingsProvider>();
    final pomodoroProv = context.read<PomodoroProvider>();
    final s = settingsProv.settings;

    final focusCtrl = TextEditingController(text: '${s.focusMinutes}');
    final shortCtrl = TextEditingController(text: '${s.shortBreakMinutes}');
    final longCtrl = TextEditingController(text: '${s.longBreakMinutes}');
    final cycleCtrl =
        TextEditingController(text: '${s.sessionsBeforeLongBreak}');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pengaturan Pomodoro'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: focusCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Fokus (menit)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: shortCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Istirahat Pendek (menit)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: longCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Istirahat Panjang (menit)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: cycleCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Jumlah Sesi Sebelum Istirahat Panjang',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              await settingsProv.updatePomodoroDurations(
                focusMinutes: int.tryParse(focusCtrl.text) ?? s.focusMinutes,
                shortBreakMinutes:
                    int.tryParse(shortCtrl.text) ?? s.shortBreakMinutes,
                longBreakMinutes:
                    int.tryParse(longCtrl.text) ?? s.longBreakMinutes,
                sessionsBeforeLongBreak:
                    int.tryParse(cycleCtrl.text) ?? s.sessionsBeforeLongBreak,
              );
              pomodoroProv.syncFromSettings(settingsProv.settings);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}