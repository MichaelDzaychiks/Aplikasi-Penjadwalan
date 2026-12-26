import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/task_provider.dart';

class TaskFilterSheet extends StatelessWidget {
  const TaskFilterSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Consumer<TaskProvider>(
      builder: (context, provider, _) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Filter & Urutkan',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      onPressed: () => provider.resetFilters(),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Urutkan Berdasarkan',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildSortChip(
                      provider,
                      TaskSortOption.dynamicPriority,
                      'Prioritas Dinamis',
                    ),
                    _buildSortChip(
                      provider,
                      TaskSortOption.deadlineAsc,
                      'Deadline Terdekat',
                    ),
                    _buildSortChip(
                      provider,
                      TaskSortOption.priorityDesc,
                      'Prioritas Manual',
                    ),
                    _buildSortChip(
                      provider,
                      TaskSortOption.newest,
                      'Terbaru',
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Status Tugas',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildStatusChip(provider, TaskStatusFilter.all, 'Semua'),
                    _buildStatusChip(provider, TaskStatusFilter.active, 'Aktif'),
                    _buildStatusChip(
                      provider,
                      TaskStatusFilter.completed,
                      'Selesai',
                    ),
                    _buildStatusChip(
                      provider,
                      TaskStatusFilter.overdue,
                      'Terlambat',
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Tingkat Prioritas',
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
                      label: const Text('Semua'),
                      selected: provider.selectedPriorityFilter == null,
                      onSelected: (_) => provider.setPriorityFilter(null),
                    ),
                    for (final level in [
                      AppConstants.priorityHigh,
                      AppConstants.priorityMedium,
                      AppConstants.priorityLow,
                    ])
                      ChoiceChip(
                        label: Text(AppConstants.priorityLabel(level)),
                        selected: provider.selectedPriorityFilter == level,
                        selectedColor: AppColors.priorityColor(level)
                            .withValues(alpha: 0.2),
                        onSelected: (_) => provider.setPriorityFilter(level),
                      ),
                  ],
                ),
                if (provider.categories.isNotEmpty) ...[
                  const SizedBox(height: 18),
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
                        label: const Text('Semua'),
                        selected: provider.selectedCategoryFilter == null,
                        onSelected: (_) => provider.setCategoryFilter(null),
                      ),
                      for (final cat in provider.categories)
                        ChoiceChip(
                          label: Text(cat.name),
                          selected: provider.selectedCategoryFilter == cat.id,
                          onSelected: (_) => provider.setCategoryFilter(cat.id),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Terapkan'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSortChip(
    TaskProvider provider,
    TaskSortOption option,
    String label,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: provider.sortOption == option,
      onSelected: (_) => provider.setSortOption(option),
    );
  }

  Widget _buildStatusChip(
    TaskProvider provider,
    TaskStatusFilter filter,
    String label,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: provider.statusFilter == filter,
      onSelected: (_) => provider.setStatusFilter(filter),
    );
  }
}