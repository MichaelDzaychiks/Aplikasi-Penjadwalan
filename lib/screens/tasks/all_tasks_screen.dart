import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/statistics_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/task/task_card.dart';
import '../../widgets/task/task_filter_sheet.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';

class AllTasksScreen extends StatefulWidget {
  const AllTasksScreen({super.key});

  @override
  State<AllTasksScreen> createState() => _AllTasksScreenState();
}

class _AllTasksScreenState extends State<AllTasksScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<TaskProvider>().searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final tasks = taskProvider.filteredTasks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Semua Tugas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => const TaskFilterSheet(),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TaskFormScreen()),
        ),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              controller: _searchController,
              onChanged: taskProvider.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Cari judul atau deskripsi tugas...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: taskProvider.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          taskProvider.setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: tasks.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.inbox_outlined,
                    title: 'Tidak ada tugas ditemukan',
                    subtitle:
                        'Coba ubah filter pencarian atau tambahkan tugas baru.',
                    actionLabel: 'Tambah Tugas',
                    onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TaskFormScreen()),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 88),
                    itemCount: tasks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      return TaskCard(
                        task: task,
                        category: taskProvider.getCategoryById(task.categoryId),
                        onTap: () {
                          if (task.id == null) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  TaskDetailScreen(taskId: task.id!),
                            ),
                          );
                        },
                        onToggleComplete: () async {
                          await taskProvider.toggleTaskCompletion(
                            task,
                            notificationsAllowed:
                                settingsProvider.settings.notificationsEnabled,
                          );
                          if (context.mounted) {
                            context.read<StatisticsProvider>().loadStatistics();
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}