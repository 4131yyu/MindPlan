import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../utility/task_data.dart';
import '../utility/task_model.dart';
import '../utility/themed_surface.dart';
import '../utility/app_tour_service.dart';

// ============================================================================
// StatisticsPage - Main Page
// ============================================================================
class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key, this.isActive = true});

  final bool isActive;

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  final ScrollController _tourScrollController = ScrollController();
  final GlobalKey _progressTourKey = GlobalKey();
  final GlobalKey _categoryTourKey = GlobalKey();
  bool _isLoadingTasks = currentUserTasks.isEmpty;
  bool _tourStartRequested = false;

  @override
  void initState() {
    super.initState();
    taskDataRevision.addListener(_handleTaskDataChanged);
    refreshCurrentUserTasks().whenComplete(() {
      if (mounted) {
        setState(() => _isLoadingTasks = false);
        _maybeStartTour();
      }
    });
    if (widget.isActive) _scheduleTourStart();
  }

  @override
  void didUpdateWidget(covariant StatisticsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) _scheduleTourStart();
  }

  void _scheduleTourStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeStartTour();
    });
  }

  void _maybeStartTour() {
    if (!widget.isActive ||
        _isLoadingTasks ||
        _tourStartRequested ||
        _progressTourKey.currentContext == null) {
      return;
    }
    _tourStartRequested = true;
    unawaited(
      AppTourService.startIfNeeded(
        context: context,
        page: AppTourService.stats,
        steps: [
          AppTourStep(
            id: 'stats_progress',
            key: _progressTourKey,
            title: 'Ringkasan Progres',
            description:
                'Pantau persentase tugas selesai, level, dan progres menuju level berikutnya.',
          ),
          AppTourStep(
            id: 'stats_categories',
            key: _categoryTourKey,
            title: 'Grafik Kategori',
            description: 'Bandingkan pembagian tugasmu menurut kategori.',
            alignment: ContentAlign.top,
          ),
        ],
        beforeFocus: (step) async {
          if (step.id != 'stats_categories') return;
          if (_tourScrollController.hasClients) {
            await _tourScrollController.animateTo(
              _tourScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
            );
          }
          await WidgetsBinding.instance.endOfFrame;
          final targetContext = _categoryTourKey.currentContext;
          if (targetContext != null && targetContext.mounted) {
            await Scrollable.ensureVisible(
              targetContext,
              duration: const Duration(milliseconds: 220),
              alignment: .48,
              curve: Curves.easeOutCubic,
            );
          }
        },
      ),
    );
  }

  void _handleTaskDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    taskDataRevision.removeListener(_handleTaskDataChanged);
    _tourScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = _Stats(currentUserTasks);
    final color = Theme.of(context).colorScheme;
    if (_isLoadingTasks && currentUserTasks.isEmpty) {
      return ThemedScaffoldBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            top: true,
            bottom: false,
            child: Center(
              child: CircularProgressIndicator(color: color.primary),
            ),
          ),
        ),
      );
    }
    return ThemedScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {},
            child: ListView(
              controller: _tourScrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 144),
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
                  const SizedBox(
                    height: 240,
                    child: Center(child: _EmptyStatisticsState()),
                  ),
                ],
                const SizedBox(height: 18),
                Padding(
                  key: _progressTourKey,
                  padding: EdgeInsets.zero,
                  child: _Hero(stats: stats),
                ),
                const SizedBox(height: 16),
                _Quest(stats: stats),
                const SizedBox(height: 16),
                _WeeklyTrendChart(stats: stats),
                const SizedBox(height: 16),
                Padding(
                  key: _categoryTourKey,
                  padding: EdgeInsets.zero,
                  child: _CategoryBreakdownChart(stats: stats),
                ),
                const SizedBox(height: 16),
                _Heatmap(stats: stats),
                const SizedBox(height: 16),
                _Card(
                  title: 'Ringkasan tugas',
                  child: LayoutBuilder(
                    builder:
                        (context, box) => GridView.count(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: box.maxWidth > 560 ? 4 : 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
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
                              color.secondary,
                            ),
                            _Pill(
                              '${stats.active}',
                              'Masih aktif',
                              Icons.bolt_rounded,
                              color.tertiary,
                            ),
                            _Pill(
                              '${stats.overdue}',
                              'Terlambat',
                              Icons.alarm_rounded,
                              color.error,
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
                        color.error,
                      ),
                      _Priority(
                        'Sedang',
                        stats.medium,
                        stats.active,
                        color.tertiary,
                      ),
                      _Priority(
                        'Rendah',
                        stats.low,
                        stats.active,
                        color.secondary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
    return ThemedCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      color: scheme.primaryContainer.withValues(alpha: .22),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: .12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.insights_outlined,
              size: 32,
              color: scheme.primary,
            ),
          ),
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
    return ThemedCard(
      padding: const EdgeInsets.all(20),
      color: color.primaryContainer,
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
    return ThemedCard(
      padding: const EdgeInsets.all(16),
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
        height: 242,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: Text(
                        'Tugas',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: c.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: LineChart(
                      LineChartData(
            minY: 0,
            maxY: 5,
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
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    space: 6,
                    fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                    child: Text(
                      value.toInt().toString(),
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.onSurfaceVariant,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= 7 || value != index.toDouble()) {
                      return const SizedBox.shrink();
                    }
                    final date = _Stats(currentUserTasks).weeklyStats[index].date;
                    return SideTitleWidget(
                      meta: meta,
                      space: 6,
                      fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                      child: Text(
                        DateFormat.E('id_ID').format(date),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: c.onSurfaceVariant,
                          fontSize: 9,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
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
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Hari',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: c.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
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
    final colors =
        Theme.of(context).brightness == Brightness.dark
            ? const [
              Color(0xFF9BB8FF),
              Color(0xFF8ADBCB),
              Color(0xFFFFC77A),
              Color(0xFFFFA9C2),
              Color(0xFFC4A7FF),
              Color(0xFF8DD6F2),
              Color(0xFFB7D986),
              Color(0xFFF1A98B),
            ]
            : const [
              Color(0xFF4169D8),
              Color(0xFF13836F),
              Color(0xFFB96500),
              Color(0xFFB54263),
              Color(0xFF7042B5),
              Color(0xFF08789E),
              Color(0xFF547B20),
              Color(0xFFA64B2A),
            ];

    final sections = <PieChartSectionData>[];
    for (final cat in sortedCategories) {
      final index = sortedCategories.indexOf(cat);
      final percent = total > 0 ? cat.value / total : 0.0;
      final color = colors[index % colors.length];
      final percentageColor =
          ThemeData.estimateBrightnessForColor(color) == Brightness.light
              ? const Color(0xFF1A1C1E)
              : Colors.white;
      sections.add(
        PieChartSectionData(
          color: color,
          value: cat.value.toDouble(),
          title: total > 0 ? '${(percent * 100).round()}%' : '',
          radius: 45,
          titleStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: percentageColor,
            shadows: [
              Shadow(
                color:
                    percentageColor == Colors.white
                        ? Colors.black.withValues(alpha: .35)
                        : Colors.white.withValues(alpha: .45),
                blurRadius: 2.5,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          badgeWidget: _BadgeLabel(label: cat.key, color: color),
          badgePositionPercentageOffset: 1.85,
        ),
      );
    }

    return _Card(
      title: 'Kategori Tugas',
      subtitle: 'Distribusi tugas per kategori',
      child: Column(
        children: [
          const SizedBox(height: 24),
          SizedBox(
            height: 350,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 30),
              child: PieChart(
                PieChartData(
                  sectionsSpace: 6,
                  centerSpaceRadius: 30,
                  sections: sections,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children:
                sortedCategories.map((cat) {
                  final index = sortedCategories.indexOf(cat);
                  return _LegendItem(
                    color: colors[index % colors.length],
                    label: cat.key,
                    value: cat.value,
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
  const _BadgeLabel({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: .65)),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 88),
      child: Text(
        label,
        softWrap: true,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 10.5,
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final int value;
  const _LegendItem({
    required this.color,
    required this.label,
    required this.value,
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
          border: Border.all(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: .4),
          ),
        ),
      ),
      const SizedBox(width: 6),
      Text.rich(
        TextSpan(
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          children: [
            TextSpan(text: label),
            TextSpan(
              text: ' ($value)',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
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
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.builder(
            padding: EdgeInsets.zero,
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
  Widget build(BuildContext context) => ThemedCard(
    padding: const EdgeInsets.all(17),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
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
    return ThemedCard(
      padding: const EdgeInsets.all(8),
      borderRadius: 12,
      color: color.withValues(alpha: .12),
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
