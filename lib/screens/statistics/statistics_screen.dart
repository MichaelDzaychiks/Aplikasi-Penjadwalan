import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../providers/statistics_provider.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<StatisticsProvider>().loadStatistics();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = context.watch<StatisticsProvider>();
    final primary = theme.colorScheme.primary;

    final maxCompleted = stats.last7Days.fold<int>(
      1,
      (prev, e) => e.completedTasks > prev ? e.completedTasks : prev,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Statistik Produktivitas')),
      body: RefreshIndicator(
        onRefresh: () => stats.loadStatistics(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                _StatSummaryCard(
                  label: 'Total Tugas',
                  value: '${stats.totalTasks}',
                  icon: Icons.list_alt_rounded,
                  color: primary,
                ),
                _StatSummaryCard(
                  label: 'Selesai',
                  value: '${stats.completedTasks}',
                  icon: Icons.check_circle_outline_rounded,
                  color: AppColors.success,
                ),
                _StatSummaryCard(
                  label: 'Belum Selesai',
                  value: '${stats.activeTasks}',
                  icon: Icons.pending_actions_rounded,
                  color: AppColors.warning,
                ),
                _StatSummaryCard(
                  label: 'Terlambat',
                  value: '${stats.overdueTasks}',
                  icon: Icons.warning_amber_rounded,
                  color: AppColors.overdue,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tingkat Penyelesaian',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${stats.completionRate.toStringAsFixed(1)}%',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (stats.completionRate / 100).clamp(0.0, 1.0),
                        minHeight: 10,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _PeriodMetric(
                          label: 'Hari Ini',
                          value: '${stats.completedToday}',
                        ),
                        _PeriodMetric(
                          label: 'Minggu Ini',
                          value: '${stats.completedThisWeek}',
                        ),
                        _PeriodMetric(
                          label: 'Bulan Ini',
                          value: '${stats.completedThisMonth}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tugas Selesai (7 Hari Terakhir)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 190,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: (maxCompleted + 1).toDouble(),
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                interval: 1,
                                getTitlesWidget: (value, _) {
                                  if (value % 1 != 0) {
                                    return const SizedBox.shrink();
                                  }
                                  return Text(
                                    value.toInt().toString(),
                                    style: theme.textTheme.labelSmall,
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, _) {
                                  final idx = value.toInt();
                                  if (idx < 0 || idx >= stats.last7Days.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      stats.last7Days[idx].label,
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: List.generate(stats.last7Days.length, (i) {
                            return BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: stats.last7Days[i].completedTasks
                                      .toDouble(),
                                  color: primary,
                                  width: 16,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (stats.totalTasks > 0) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Distribusi Status Tugas',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 170,
                        child: PieChart(
                          PieChartData(
                            centerSpaceRadius: 38,
                            sectionsSpace: 2,
                            sections: [
                              if (stats.completedTasks > 0)
                                PieChartSectionData(
                                  value: stats.completedTasks.toDouble(),
                                  title: '${stats.completedTasks}',
                                  color: AppColors.success,
                                  radius: 42,
                                  titleStyle: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if ((stats.activeTasks - stats.overdueTasks) > 0)
                                PieChartSectionData(
                                  value: (stats.activeTasks - stats.overdueTasks)
                                      .toDouble(),
                                  title:
                                      '${stats.activeTasks - stats.overdueTasks}',
                                  color: AppColors.warning,
                                  radius: 42,
                                  titleStyle: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (stats.overdueTasks > 0)
                                PieChartSectionData(
                                  value: stats.overdueTasks.toDouble(),
                                  title: '${stats.overdueTasks}',
                                  color: AppColors.overdue,
                                  radius: 42,
                                  titleStyle: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Fokus Pomodoro',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _PeriodMetric(
                          label: 'Total Sesi',
                          value: '${stats.totalPomodoroSessions}',
                        ),
                        _PeriodMetric(
                          label: 'Hari Ini',
                          value: '${stats.todayFocusMinutes} mnt',
                        ),
                        _PeriodMetric(
                          label: 'Total Fokus',
                          value: '${stats.totalFocusMinutes} mnt',
                        ),
                      ],
                    ),
                    if (stats.recentPomodoroSessions.isNotEmpty) ...[
                      const Divider(height: 24),
                      for (final session in stats.recentPomodoroSessions)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(Icons.timer_rounded, color: primary),
                          title: Text(
                            'Sesi Fokus • ${session.durationMinutes} menit',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            DateFormatter.dateTimeShort(session.completedAt),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatSummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatSummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 22),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodMetric extends StatelessWidget {
  final String label;
  final String value;

  const _PeriodMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}