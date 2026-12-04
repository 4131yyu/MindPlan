import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../utility/task_data.dart';
import '../utility/task_model.dart';

// ============================================================================
// StatisticsPage - Main Page
// ============================================================================
class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  @override
  void initState() {
    super.initState();
    refreshCurrentUserTasks().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final stats = _Stats(currentUserTasks);
    final color = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {},
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 112),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Perjalananmu',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const Text('Sedikit progres setiap hari berarti.'),
                      ],
                    ),
                  ),
                  CircleAvatar(
                    backgroundColor: color.primaryContainer,
                    child: Icon(Icons.insights_rounded, color: color.primary),
                  ),
                ],
              ),
              if (stats.total == 0) ...[
                const SizedBox(height: 16),
                const _EmptyStatisticsState(),
              ],
              const SizedBox(height: 18),
              _Hero(stats: stats),
              const SizedBox(height: 16),
              _Quest(stats: stats),
              const SizedBox(height: 16),
              _WeeklyTrendChart(stats: stats),
              const SizedBox(height: 16),
              _CategoryBreakdownChart(stats: stats),
              const SizedBox(height: 16),
              _Heatmap(stats: stats),
              const SizedBox(height: 16),
              _Card(
                title: 'Ringkasan tugas',
                child: LayoutBuilder(
                  builder:
                      (context, box) => GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: box.maxWidth > 560 ? 4 : 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.6,
                        children: [
                          _Pill(
                            '${stats.total}',
                            'Total tugas',
                            Icons.checklist_rounded,
                            color.primary,
                          ),
                          _Pill(
                            '${stats.completed}',
                            'Terselesaikan',
                            Icons.verified_rounded,
                            const Color(0xFF588A72),
                          ),
                          _Pill(
                            '${stats.active}',
                            'Masih aktif',
                            Icons.bolt_rounded,
                            const Color(0xFFB88952),
                          ),
                          _Pill(
                            '${stats.overdue}',
                            'Terlambat',
                            Icons.alarm_rounded,
                            const Color(0xFFB96C72),
                          ),
                        ],
                      ),
                ),
              ),
              const SizedBox(height: 16),
              _Card(
                title: 'Prioritas yang perlu dijaga',
                child: Column(
                  children: [
                    _Priority(
                      'Tinggi',
                      stats.high,
                      stats.active,
                      const Color(0xFFB96C72),
                    ),
                    _Priority(
                      'Sedang',
                      stats.medium,
                      stats.active,
                      const Color(0xFFB88952),
                    ),
                    _Priority(
                      'Rendah',
                      stats.low,
                      stats.active,
                      const Color(0xFF4C8B88),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyStatisticsState extends StatelessWidget {
  const _EmptyStatisticsState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant, width: 1),
      ),
      child: Column(
        children: [
          Icon(Icons.insights_outlined, size: 32, color: scheme.primary),
          const SizedBox(height: 10),
          Text(
            'Statistik akan muncul di sini',
            style: TextStyle(
              color: scheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tambahkan tugas untuk mulai melihat progres dan analisis.',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// _Stats - Data computation class
// ============================================================================
class _Stats {
  final List<Task> tasks;
  _Stats(List<Task> all) : tasks = all.where((task) => task.isValid()).toList();
  int get total => tasks.length;
  int get completed => tasks.where((task) => task.isDone).length;
  int get active => total - completed;
  int get overdue => tasks.where((task) => task.isOverdue()).length;
  int get high => _open('Tinggi');
  int get medium => _open('Sedang');
  int get low => _open('Rendah');
  int _open(String value) =>
      tasks.where((task) => !task.isDone && task.priority == value).length;
  int get rate => total == 0 ? 0 : (completed * 100 / total).round();
  int get level => completed ~/ 5 + 1;
  int get levelProgress => completed % 5;
  int get streak {
    final days =
        tasks
            .where((task) => task.completedAt != null)
            .map((task) => _day(task.completedAt!))
            .toSet();
    var cursor = _day(DateTime.now());
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var count = 0;
    while (days.contains(cursor)) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  int get todayTotal =>
      tasks.where((task) => _same(task.deadline, DateTime.now())).length;
  int get todayDone =>
      tasks
          .where((task) => task.isDone && _same(task.deadline, DateTime.now()))
          .length;

  List<_DailyStat> get weeklyStats {
    final now = _day(DateTime.now());
    return List.generate(7, (index) {
      final date = now.subtract(Duration(days: 6 - index));
      final done =
          tasks
              .where(
                (task) =>
                    task.isDone &&
                    task.completedAt != null &&
                    _same(task.completedAt!, date),
              )
              .length;
      final created = tasks.where((task) => _same(task.createdAt, date)).length;
      return _DailyStat(date, done, created);
    });
  }

  List<_DailyStat> get monthlyStats {
    final now = _day(DateTime.now());
    return List.generate(30, (index) {
      final date = now.subtract(Duration(days: 29 - index));
      final done =
          tasks
              .where(
                (task) =>
                    task.isDone &&
                    task.completedAt != null &&
                    _same(task.completedAt!, date),
              )
              .length;
      final created = tasks.where((task) => _same(task.createdAt, date)).length;
      return _DailyStat(date, done, created);
    });
  }

  Map<String, int> get categoryStats {
    final map = <String, int>{};
    for (final task in tasks.where((t) => t.isValid())) {
      map[task.category] = (map[task.category] ?? 0) + 1;
    }
    return map;
  }

  List<_Day> get heatmap {
    final now = _day(DateTime.now());
    return List.generate(28, (index) {
      final date = now.subtract(Duration(days: 27 - index));
      return _Day(
        date,
        tasks
            .where(
              (task) =>
                  task.completedAt != null && _same(task.completedAt!, date),
            )
            .length,
      );
    });
  }
}

DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);
bool _same(DateTime a, DateTime b) => _day(a) == _day(b);

class _Day {
  final DateTime date;
  final int count;
  const _Day(this.date, this.count);
}

class _DailyStat {
  final DateTime date;
  final int completed;
  final int created;
  const _DailyStat(this.date, this.completed, this.created);
}

// ============================================================================
// _Hero - Top hero section with level and progress
// ============================================================================
class _Hero extends StatelessWidget {
  final _Stats stats;
  const _Hero({required this.stats});
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.primaryContainer,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.outlineVariant, width: 1),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            height: 100,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 100,
                  height: 100,
                  child: CircularProgressIndicator(
                    value: stats.rate / 100,
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    color: color.primary,
                    backgroundColor: color.onPrimaryContainer.withValues(
                      alpha: .12,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${stats.rate}%',
                      style: TextStyle(
                        color: color.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                        fontSize: 24,
                      ),
                    ),
                    Text(
                      'SELESAI',
                      style: TextStyle(
                        color: color.onPrimaryContainer.withValues(alpha: .65),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Level ${stats.level}',
                  style: TextStyle(
                    color: color.onPrimaryContainer,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${stats.completed} tugas terselesaikan',
                  style: TextStyle(
                    color: color.onPrimaryContainer.withValues(alpha: .8),
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: stats.levelProgress / 5,
                    minHeight: 7,
                    color: color.primary,
                    backgroundColor: color.onPrimaryContainer.withValues(
                      alpha: .12,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${5 - stats.levelProgress} tugas lagi ke level berikutnya',
                  style: TextStyle(
                    color: color.onPrimaryContainer.withValues(alpha: .65),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// _Quest - Daily quest / streak card
// ============================================================================
class _Quest extends StatelessWidget {
  final _Stats stats;
  const _Quest({required this.stats});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final progress =
        stats.todayTotal == 0 ? 0.0 : stats.todayDone / stats.todayTotal;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant, width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: c.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.local_fire_department_rounded,
              color: c.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${stats.streak} hari streak',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: c.onSurface,
                    fontSize: 17,
                  ),
                ),
                Text(
                  stats.todayTotal == 0
                      ? 'Belum ada deadline hari ini.'
                      : '${stats.todayDone}/${stats.todayTotal} tugas hari ini selesai',
                  style: TextStyle(color: c.onSurfaceVariant, fontSize: 12),
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    color: c.primary,
                    backgroundColor: c.outlineVariant.withValues(alpha: .45),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// _WeeklyTrendChart - Line chart for weekly trends
// ============================================================================
class _WeeklyTrendChart extends StatelessWidget {
  final _Stats stats;
  const _WeeklyTrendChart({required this.stats});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final isDark = c.brightness == Brightness.dark;

    return _Card(
      title: 'Tren Mingguan',
      subtitle: '7 hari terakhir',
      child: SizedBox(
        height: 200,
        child: LineChart(
          LineChartData(
            minY: 0,
            maxY: 5,
            lineBarsData: [
              LineChartBarData(
                spots: List.generate(
                  7,
                  (i) => FlSpot(
                    i.toDouble(),
                    _Stats(
                      currentUserTasks,
                    ).weeklyStats[i].completed.toDouble(),
                  ),
                ),
                isCurved: true,
                color: Theme.of(context).colorScheme.primary,
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter:
                      (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 4,
                        color: Theme.of(context).colorScheme.primary,
                        strokeWidth: 2,
                        strokeColor: Theme.of(context).colorScheme.surface,
                      ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: isDark ? 0.2 : 0.15),
                ),
              ),
              LineChartBarData(
                spots: List.generate(
                  7,
                  (i) => FlSpot(
                    i.toDouble(),
                    _Stats(currentUserTasks).weeklyStats[i].created.toDouble(),
                  ),
                ),
                isCurved: true,
                color: Theme.of(context).colorScheme.tertiary,
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter:
                      (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 3,
                        color: Theme.of(context).colorScheme.tertiary,
                        strokeWidth: 1,
                        strokeColor: Theme.of(context).colorScheme.surface,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// _CategoryBreakdownChart - Pie chart for category distribution
// ============================================================================
class _CategoryBreakdownChart extends StatelessWidget {
  final _Stats stats;
  const _CategoryBreakdownChart({required this.stats});
  @override
  Widget build(BuildContext context) {
    final categories =
        _Stats(currentUserTasks).categoryStats.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    final total = categories.fold(0, (a, b) => a + b.value);

    if (total == 0) return const SizedBox();

    final sortedCategories = categories.toList();
    final colors = [
      Theme.of(context).colorScheme.primary,
      const Color(0xFF588A72),
      const Color(0xFFB88952),
      const Color(0xFFB96C72),
      const Color(0xFF887CA8),
      const Color(0xFF4C8B88),
      const Color(0xFFB27F93),
      const Color(0xFFB0925A),
    ];

    final sections = <PieChartSectionData>[];
    for (final cat in sortedCategories) {
      final index = sortedCategories.indexOf(cat);
      final percent = total > 0 ? cat.value / total : 0.0;
      final color = colors[index % colors.length];
      sections.add(
        PieChartSectionData(
          color: color,
          value: cat.value.toDouble(),
          title: total > 0 ? '${(percent * 100).round()}%' : '',
          radius: 55,
          titleStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFCFD5DF),
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          badgeWidget: _BadgeLabel(
            label: cat.key,
            color: color,
            isDark: Theme.of(context).colorScheme.brightness == Brightness.dark,
          ),
          badgePositionPercentageOffset: 1.6,
        ),
      );
    }

    return _Card(
      title: 'Kategori Tugas',
      subtitle: 'Distribusi tugas per kategori',
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 6,
                centerSpaceRadius: 30,
                sections: sections,
              ),
            ),
          ),
          const SizedBox(height: 36),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children:
                sortedCategories.map((cat) {
                  final index = sortedCategories.indexOf(cat);
                  final colors = [
                    Theme.of(context).colorScheme.primary,
                    const Color(0xFF588A72),
                    const Color(0xFFB88952),
                    const Color(0xFFB96C72),
                    const Color(0xFF887CA8),
                    const Color(0xFF4C8B88),
                    const Color(0xFFB27F93),
                    const Color(0xFFB0925A),
                  ];
                  return _LegendItem(
                    color: colors[index % colors.length],
                    label: cat.key,
                    value: cat.value,
                    isDark:
                        Theme.of(context).colorScheme.brightness ==
                        Brightness.dark,
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }
}

class _BadgeLabel extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;
  const _BadgeLabel({
    required this.label,
    required this.color,
    this.isDark = false,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.2),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ],
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 9,
        color: isDark ? const Color(0xFF24292F) : const Color(0xFFCFD5DF),
        fontWeight: FontWeight.bold,
        shadows: [
          Shadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 1,
            offset: const Offset(0, 1),
          ),
        ],
      ),
    ),
  );
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final int value;
  final bool isDark;
  const _LegendItem({
    required this.color,
    required this.label,
    required this.value,
    this.isDark = false,
  });
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 1,
              offset: const Offset(0, 1),
            ),
          ],
        ),
      ),
      const SizedBox(width: 6),
      Text(
        '$label ($value)',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ],
  );
}

class _Heatmap extends StatelessWidget {
  final _Stats stats;
  const _Heatmap({required this.stats});
  @override
  Widget build(BuildContext context) {
    final max = _Stats(
      currentUserTasks,
    ).heatmap.fold<int>(1, (a, b) => a > b.count ? a : b.count);
    return _Card(
      title: 'Track record',
      subtitle: '28 hari penyelesaian tugas',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 28,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemBuilder: (_, index) {
              final day = _Stats(currentUserTasks).heatmap[index];
              final opacity =
                  day.count == 0 ? .10 : .28 + day.count / max * .72;
              return Tooltip(
                message:
                    '${DateFormat('d MMM', 'id_ID').format(day.date)}: ${day.count} tugas selesai',
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: opacity),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Sedikit',
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              ...List.generate(
                4,
                (i) => Container(
                  width: 13,
                  height: 13,
                  margin: const EdgeInsets.only(left: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: .18 + i * .25),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Banyak',
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// _Card - Reusable card widget
// ============================================================================
class _Card extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  const _Card({required this.title, required this.child, this.subtitle});
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: Theme.of(context).colorScheme.outlineVariant,
        width: 1,
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}

// ============================================================================
// _Pill - Stat pill widget
// ============================================================================
class _Pill extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color;
  const _Pill(this.value, this.label, this.icon, this.color);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// _Priority - Priority progress bar
// ============================================================================
class _Priority extends StatelessWidget {
  final String label;
  final int value, total;
  final Color color;
  const _Priority(this.label, this.value, this.total, this.color);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: total == 0 ? 0.0 : value / total,
                minHeight: 10,
                color: color,
                backgroundColor: color.withValues(alpha: .12),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
