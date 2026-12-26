import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/task_model.dart';
import '../../providers/settings_provider.dart';
import '../../providers/statistics_provider.dart';
import '../../providers/task_provider.dart';

class TaskFormScreen extends StatefulWidget {
  final TaskModel? existingTask;
  final DateTime? initialDate;

  const TaskFormScreen({
    super.key,
    this.existingTask,
    this.initialDate,
  });

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;

  late DateTime _taskDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  DateTime? _deadline;
  late int _priority;
  int? _categoryId;

  late bool _reminderEnabled;
  late int _reminderOffsetMinutes;
  DateTime? _customReminderTime;
  bool _useCustomReminder = false;

  late String _recurrenceType;
  late int _recurrenceInterval;
  late List<int> _recurrenceDays;

  bool _isSaving = false;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.existingTask;
    final defaultOffset =
        context.read<SettingsProvider>().settings.defaultReminderOffset;

    _titleController = TextEditingController(text: task?.title ?? '');
    _descController = TextEditingController(text: task?.description ?? '');
    _taskDate = task?.taskDate ?? widget.initialDate ?? DateTime.now();
    _startTime = _parseTime(task?.startTime);
    _endTime = _parseTime(task?.endTime);
    _deadline = task?.deadline;
    _priority = task?.priority ?? AppConstants.priorityMedium;
    _categoryId = task?.categoryId;

    _reminderEnabled = task?.reminderEnabled ?? false;
    _reminderOffsetMinutes = task?.reminderOffsetMinutes ?? defaultOffset;
    _customReminderTime = task?.reminderTime;
    _useCustomReminder =
        task != null && task.reminderEnabled && task.deadline == null;

    _recurrenceType = task?.recurrenceType ?? AppConstants.recurrenceNone;
    _recurrenceInterval = task?.recurrenceInterval ?? 1;
    _recurrenceDays = List<int>.from(task?.recurrenceDays ?? const []);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  TimeOfDay? _parseTime(String? hhmm) {
    if (hhmm == null || !hhmm.contains(':')) return null;
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  String? _formatTime(TimeOfDay? time) {
    if (time == null) return null;
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickTaskDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _taskDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _taskDate = picked);
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart
        ? (_startTime ?? TimeOfDay.now())
        : (_endTime ?? _startTime ?? TimeOfDay.now());
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? _taskDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _deadline != null
          ? TimeOfDay.fromDateTime(_deadline!)
          : const TimeOfDay(hour: 23, minute: 59),
    );
    if (time == null) return;

    setState(() {
      _deadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _pickCustomReminder() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _customReminderTime ?? _taskDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _customReminderTime != null
          ? TimeOfDay.fromDateTime(_customReminderTime!)
          : TimeOfDay.now(),
    );
    if (time == null) return;

    setState(() {
      _useCustomReminder = true;
      _customReminderTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  DateTime? _resolveReminderTime() {
    if (!_reminderEnabled) return null;
    if (_useCustomReminder && _customReminderTime != null) {
      return _customReminderTime;
    }
    if (_deadline != null) {
      return _deadline!.subtract(Duration(minutes: _reminderOffsetMinutes));
    }
    if (_startTime != null) {
      final startDt = DateTime(
        _taskDate.year,
        _taskDate.month,
        _taskDate.day,
        _startTime!.hour,
        _startTime!.minute,
      );
      return startDt.subtract(Duration(minutes: _reminderOffsetMinutes));
    }
    return _customReminderTime;
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) return;
    if (_recurrenceType == AppConstants.recurrenceCustomDays &&
        _recurrenceDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal satu hari pengulangan.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final now = DateTime.now();
    final reminderTime = _resolveReminderTime();
    final taskProvider = context.read<TaskProvider>();
    final notificationsAllowed =
        context.read<SettingsProvider>().settings.notificationsEnabled;

    final task = TaskModel(
      id: widget.existingTask?.id,
      title: _titleController.text.trim(),
      description: _descController.text.trim().isEmpty
          ? null
          : _descController.text.trim(),
      taskDate: _taskDate,
      startTime: _formatTime(_startTime),
      endTime: _formatTime(_endTime),
      deadline: _deadline,
      priority: _priority,
      categoryId: _categoryId,
      isCompleted: widget.existingTask?.isCompleted ?? false,
      completedAt: widget.existingTask?.completedAt,
      reminderEnabled: _reminderEnabled && reminderTime != null,
      reminderOffsetMinutes: _reminderOffsetMinutes,
      reminderTime: reminderTime,
      recurrenceType: _recurrenceType,
      recurrenceInterval: _recurrenceInterval,
      recurrenceDays: _recurrenceDays,
      createdAt: widget.existingTask?.createdAt ?? now,
      updatedAt: now,
    );

    if (_isEditing) {
      await taskProvider.updateTask(
        task,
        notificationsAllowed: notificationsAllowed,
      );
    } else {
      await taskProvider.addTask(
        task,
        notificationsAllowed: notificationsAllowed,
      );
    }

    if (mounted) {
      await context.read<StatisticsProvider>().loadStatistics();
      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = context.watch<TaskProvider>().categories;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Tugas' : 'Tambah Tugas'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveTask,
            child: Text(
              'Simpan',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Judul Tugas',
                hintText: 'Contoh: Kerjakan laporan proyek PAB',
              ),
              validator: (val) => val == null || val.trim().isEmpty
                  ? 'Judul tugas wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (Opsional)',
                hintText: 'Tambahkan catatan detail atau langkah pengerjaan',
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Prioritas Manual',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final level in [
                  AppConstants.priorityHigh,
                  AppConstants.priorityMedium,
                  AppConstants.priorityLow,
                ]) ...[
                  Expanded(
                    child: _PriorityOptionCard(
                      priority: level,
                      selected: _priority == level,
                      onTap: () => setState(() => _priority = level),
                    ),
                  ),
                  if (level != AppConstants.priorityLow)
                    const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Jadwal & Deadline',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.calendar_today_rounded),
                    title: const Text('Tanggal Tugas'),
                    subtitle: Text(DateFormatter.fullDate(_taskDate)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _pickTaskDate,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.access_time_rounded),
                    title: const Text('Waktu Mulai & Selesai'),
                    subtitle: Text(
                      _startTime == null
                          ? 'Belum diatur'
                          : _endTime == null
                              ? _formatTime(_startTime)!
                              : '${_formatTime(_startTime)} - ${_formatTime(_endTime)}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => _pickTime(isStart: true),
                          child: const Text('Mulai'),
                        ),
                        TextButton(
                          onPressed: () => _pickTime(isStart: false),
                          child: const Text('Selesai'),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(
                      Icons.event_available_rounded,
                      color: _deadline != null ? AppColors.priorityHigh : null,
                    ),
                    title: const Text('Deadline'),
                    subtitle: Text(
                      _deadline != null
                          ? DateFormatter.dateTimeShort(_deadline!)
                          : 'Tanpa deadline',
                    ),
                    trailing: _deadline != null
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() => _deadline = null),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: _pickDeadline,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Kategori',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Tanpa Kategori'),
                  selected: _categoryId == null,
                  onSelected: (_) => setState(() => _categoryId = null),
                ),
                for (final cat in categories)
                  ChoiceChip(
                    avatar: CircleAvatar(
                      backgroundColor: AppColors.fromHex(cat.colorHex),
                      radius: 6,
                    ),
                    label: Text(cat.name),
                    selected: _categoryId == cat.id,
                    onSelected: (_) => setState(() => _categoryId = cat.id),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: const Text('Aktifkan Pengingat'),
                    subtitle: Text(
                      _reminderEnabled
                          ? (_resolveReminderTime() != null
                              ? DateFormatter.dateTimeShort(
                                  _resolveReminderTime()!,
                                )
                              : 'Atur deadline atau waktu kustom')
                          : 'Notifikasi dimatikan',
                    ),
                    value: _reminderEnabled,
                    onChanged: (val) => setState(() => _reminderEnabled = val),
                  ),
                  if (_reminderEnabled) ...[
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final offset in AppConstants.reminderOffsets)
                                ChoiceChip(
                                  label: Text(
                                    AppConstants.reminderOffsetLabel(offset),
                                  ),
                                  selected: !_useCustomReminder &&
                                      _reminderOffsetMinutes == offset,
                                  onSelected: (_) => setState(() {
                                    _useCustomReminder = false;
                                    _reminderOffsetMinutes = offset;
                                  }),
                                ),
                              ChoiceChip(
                                label: const Text('Waktu Kustom'),
                                selected: _useCustomReminder,
                                onSelected: (_) => _pickCustomReminder(),
                              ),
                            ],
                          ),
                          if (_useCustomReminder) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _pickCustomReminder,
                              icon: const Icon(Icons.edit_calendar_rounded),
                              label: Text(
                                _customReminderTime != null
                                    ? DateFormatter.dateTimeShort(
                                        _customReminderTime!,
                                      )
                                    : 'Pilih Tanggal & Jam Pengingat',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Pengulangan Tugas',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in [
                  AppConstants.recurrenceNone,
                  AppConstants.recurrenceDaily,
                  AppConstants.recurrenceWeekly,
                  AppConstants.recurrenceMonthly,
                  AppConstants.recurrenceCustomDays,
                ])
                  ChoiceChip(
                    label: Text(AppConstants.recurrenceLabel(type)),
                    selected: _recurrenceType == type,
                    onSelected: (_) => setState(() => _recurrenceType = type),
                  ),
              ],
            ),
            if (_recurrenceType == AppConstants.recurrenceCustomDays) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: [
                  for (int day = 1; day <= 7; day++)
                    FilterChip(
                      label: Text(DateFormatter.shortDayName(day)),
                      selected: _recurrenceDays.contains(day),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _recurrenceDays.add(day);
                          } else {
                            _recurrenceDays.remove(day);
                          }
                        });
                      },
                    ),
                ],
              ),
            ] else if (_recurrenceType != AppConstants.recurrenceNone) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Interval pengulangan:'),
                  const Spacer(),
                  IconButton(
                    onPressed: _recurrenceInterval > 1
                        ? () => setState(() => _recurrenceInterval--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '$_recurrenceInterval',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _recurrenceInterval++),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveTask,
                icon: const Icon(Icons.check_rounded),
                label: Text(_isEditing ? 'Simpan Perubahan' : 'Buat Tugas'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityOptionCard extends StatelessWidget {
  final int priority;
  final bool selected;
  final VoidCallback onTap;

  const _PriorityOptionCard({
    required this.priority,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.priorityColor(priority);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : Theme.of(context).dividerColor,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(Icons.flag_rounded, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              AppConstants.priorityLabel(priority),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}