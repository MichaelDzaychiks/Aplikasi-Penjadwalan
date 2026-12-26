import 'package:flutter/material.dart';
import '../core/utils/date_formatter.dart';
import '../core/utils/priority_calculator.dart';
import '../models/category_model.dart';
import '../models/task_completion_log_model.dart';
import '../models/task_model.dart';
import '../repositories/category_repository.dart';
import '../repositories/task_repository.dart';
import '../services/notification_service.dart';
import '../services/recurrence_service.dart';

enum TaskSortOption {
  dynamicPriority,
  deadlineAsc,
  priorityDesc,
  newest,
}

enum TaskStatusFilter {
  all,
  active,
  completed,
  overdue,
}

class TaskProvider extends ChangeNotifier {
  final TaskRepository _taskRepository = TaskRepository();
  final CategoryRepository _categoryRepository = CategoryRepository();

  List<TaskModel> _tasks = [];
  List<CategoryModel> _categories = [];
  bool _isLoading = false;

  String _searchQuery = '';
  int? _selectedPriorityFilter;
  int? _selectedCategoryFilter;
  TaskStatusFilter _statusFilter = TaskStatusFilter.all;
  TaskSortOption _sortOption = TaskSortOption.dynamicPriority;

  List<TaskModel> get allTasks => _tasks;
  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;

  String get searchQuery => _searchQuery;
  int? get selectedPriorityFilter => _selectedPriorityFilter;
  int? get selectedCategoryFilter => _selectedCategoryFilter;
  TaskStatusFilter get statusFilter => _statusFilter;
  TaskSortOption get sortOption => _sortOption;

  List<TaskModel> get todayTasks {
    final today = DateTime.now();
    final list = _tasks.where((t) {
      final isToday = DateFormatter.isSameDay(t.taskDate, today);
      final isOverdueActive = !t.isCompleted && t.isOverdue;
      return isToday || isOverdueActive;
    }).toList();
    return _sortTasks(list, TaskSortOption.dynamicPriority);
  }

  List<TaskModel> get todayActiveTasks =>
      todayTasks.where((t) => !t.isCompleted).toList();

  List<TaskModel> get todayCompletedTasks =>
      todayTasks.where((t) => t.isCompleted).toList();

  List<TaskModel> get upcomingDeadlineTasks {
    final now = DateTime.now();
    final limit = now.add(const Duration(hours: 48));
    final list = _tasks.where((t) {
      if (t.isCompleted || t.deadline == null) return false;
      return t.deadline!.isBefore(limit);
    }).toList();
    return _sortTasks(list, TaskSortOption.dynamicPriority);
  }

  List<TaskModel> get filteredTasks {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = _tasks.where((t) {
      if (query.isNotEmpty) {
        final matchTitle = t.title.toLowerCase().contains(query);
        final matchDesc = (t.description ?? '').toLowerCase().contains(query);
        if (!matchTitle && !matchDesc) return false;
      }
      if (_selectedPriorityFilter != null &&
          t.priority != _selectedPriorityFilter) {
        return false;
      }
      if (_selectedCategoryFilter != null &&
          t.categoryId != _selectedCategoryFilter) {
        return false;
      }
      switch (_statusFilter) {
        case TaskStatusFilter.active:
          if (t.isCompleted) return false;
          break;
        case TaskStatusFilter.completed:
          if (!t.isCompleted) return false;
          break;
        case TaskStatusFilter.overdue:
          if (!t.isOverdue) return false;
          break;
        case TaskStatusFilter.all:
          break;
      }
      return true;
    }).toList();

    return _sortTasks(filtered, _sortOption);
  }

  List<TaskModel> getTasksForDate(DateTime date) {
    final list = _tasks
        .where((t) => DateFormatter.isSameDay(t.taskDate, date))
        .toList();
    return _sortTasks(list, TaskSortOption.dynamicPriority);
  }

  CategoryModel? getCategoryById(int? id) {
    if (id == null) return null;
    for (final cat in _categories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();
    _tasks = await _taskRepository.getAllTasks();
    _categories = await _categoryRepository.getAll(type: 'task');
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addTask(TaskModel task, {bool notificationsAllowed = true}) async {
    final id = await _taskRepository.insertTask(task);
    final savedTask = task.copyWith(id: id);
    if (notificationsAllowed && savedTask.reminderEnabled) {
      await NotificationService.instance.scheduleTaskReminder(savedTask);
    }
    await loadAll();
  }

  Future<void> updateTask(TaskModel task, {bool notificationsAllowed = true}) async {
    await _taskRepository.updateTask(task);
    if (task.id != null) {
      if (notificationsAllowed && task.reminderEnabled && !task.isCompleted) {
        await NotificationService.instance.scheduleTaskReminder(task);
      } else {
        await NotificationService.instance.cancelTaskReminder(task.id!);
      }
    }
    await loadAll();
  }

  Future<void> deleteTask(int id) async {
    await NotificationService.instance.cancelTaskReminder(id);
    await _taskRepository.deleteTask(id);
    await loadAll();
  }

  Future<void> toggleTaskCompletion(
    TaskModel task, {
    bool notificationsAllowed = true,
  }) async {
    if (task.id == null) return;
    final now = DateTime.now();

    if (!task.isCompleted) {
      final wasOnTime =
          task.deadline == null || !now.isAfter(task.deadline!);

      await _taskRepository.insertCompletionLog(
        TaskCompletionLogModel(
          taskId: task.id,
          taskTitleSnapshot: task.title,
          completedAt: now,
          wasOnTime: wasOnTime,
        ),
      );

      if (task.isRecurring) {
        final nextOccurrence = RecurrenceService.generateNextOccurrence(task);
        if (nextOccurrence != null) {
          await _taskRepository.updateTask(nextOccurrence);
          if (notificationsAllowed && nextOccurrence.reminderEnabled) {
            await NotificationService.instance
                .scheduleTaskReminder(nextOccurrence);
          } else {
            await NotificationService.instance.cancelTaskReminder(task.id!);
          }
        }
      } else {
        final completed = task.copyWith(
          isCompleted: true,
          completedAt: now,
          updatedAt: now,
        );
        await _taskRepository.updateTask(completed);
        await NotificationService.instance.cancelTaskReminder(task.id!);
      }
    } else {
      final reverted = task.copyWith(
        isCompleted: false,
        clearCompletedAt: true,
        updatedAt: now,
      );
      await _taskRepository.updateTask(reverted);
      if (notificationsAllowed && reverted.reminderEnabled) {
        await NotificationService.instance.scheduleTaskReminder(reverted);
      }
    }

    await loadAll();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setPriorityFilter(int? priority) {
    _selectedPriorityFilter = priority;
    notifyListeners();
  }

  void setCategoryFilter(int? categoryId) {
    _selectedCategoryFilter = categoryId;
    notifyListeners();
  }

  void setStatusFilter(TaskStatusFilter filter) {
    _statusFilter = filter;
    notifyListeners();
  }

  void setSortOption(TaskSortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedPriorityFilter = null;
    _selectedCategoryFilter = null;
    _statusFilter = TaskStatusFilter.all;
    _sortOption = TaskSortOption.dynamicPriority;
    notifyListeners();
  }

  List<TaskModel> _sortTasks(List<TaskModel> source, TaskSortOption option) {
    final active = source.where((t) => !t.isCompleted).toList();
    final completed = source.where((t) => t.isCompleted).toList();

    active.sort((a, b) {
      switch (option) {
        case TaskSortOption.dynamicPriority:
          return PriorityCalculator.compareActiveTasks(
            scoreA: a.dynamicPriorityScore,
            scoreB: b.dynamicPriorityScore,
            deadlineA: a.deadline,
            deadlineB: b.deadline,
            priorityA: a.priority,
            priorityB: b.priority,
            createdAtA: a.createdAt,
            createdAtB: b.createdAt,
          );
        case TaskSortOption.deadlineAsc:
          if (a.deadline != null && b.deadline != null) {
            return a.deadline!.compareTo(b.deadline!);
          }
          if (a.deadline != null) return -1;
          if (b.deadline != null) return 1;
          return a.taskDate.compareTo(b.taskDate);
        case TaskSortOption.priorityDesc:
          final cmp = b.priority.compareTo(a.priority);
          if (cmp != 0) return cmp;
          return b.dynamicPriorityScore.compareTo(a.dynamicPriorityScore);
        case TaskSortOption.newest:
          return b.createdAt.compareTo(a.createdAt);
      }
    });

    completed.sort((a, b) {
      final timeA = a.completedAt ?? a.updatedAt;
      final timeB = b.completedAt ?? b.updatedAt;
      return timeB.compareTo(timeA);
    });

    return [...active, ...completed];
  }
}