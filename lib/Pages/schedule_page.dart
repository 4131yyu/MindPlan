import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:project_application_uas/Pages/Task_detail_Page.dart';
import 'package:project_application_uas/utility/task_card.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import 'package:project_application_uas/utility/task_data.dart';
import 'package:project_application_uas/utility/task_model.dart';
import 'package:project_application_uas/utility/notification.dart';
import 'package:project_application_uas/utility/app_tour_service.dart';
import '../utility/themed_surface.dart';

class ScheduleWidget extends StatefulWidget {
  final VoidCallback? onRefresh;
  final bool isActive;

  const ScheduleWidget({super.key, this.onRefresh, this.isActive = true});

  @override
  State<ScheduleWidget> createState() => _ScheduleWidgetState();
}

class _ScheduleWidgetState extends State<ScheduleWidget> {
  DateTime _selectedDate = DateTime.now();
  final CalendarController _calendarController = CalendarController();
  final GlobalKey _calendarTourKey = GlobalKey();
  final GlobalKey _taskListTourKey = GlobalKey();
  bool _isLoadingTasks = currentUserTasks.isEmpty;
  bool _tourStartRequested = false;

  @override
  void dispose() {
    AppTourService.activityRevision.removeListener(_handleTourActivityChanged);
    _calendarController.dispose();
    super.dispose();
  }

  void _refreshData() {
    // Use post frame callback to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          // Trigger rebuild with updated data
        });
        if (widget.onRefresh != null) {
          widget.onRefresh!();
        }
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _calendarController.selectedDate = _selectedDate;
    AppTourService.activityRevision.addListener(_handleTourActivityChanged);
    refreshCurrentUserTasks().whenComplete(() {
      if (mounted) {
        setState(() => _isLoadingTasks = false);
        _scheduleTourStart();
      }
    });
    if (widget.isActive) _scheduleTourStart();
  }

  @override
  void didUpdateWidget(covariant ScheduleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) _scheduleTourStart();
  }

  void _scheduleTourStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeStartTour();
    });
  }

  void _handleTourActivityChanged() {
    if (mounted && widget.isActive && !AppTourService.isShowing) {
      _scheduleTourStart();
    }
  }

  void _maybeStartTour() {
    if (!widget.isActive ||
        AppTourService.isShowing ||
        _tourStartRequested ||
        _isLoadingTasks ||
        _calendarTourKey.currentContext == null ||
        _taskListTourKey.currentContext == null) {
      return;
    }
    _tourStartRequested = true;
    unawaited(
      AppTourService.startIfNeeded(
        context: context,
        page: AppTourService.schedule,
        steps: [
          AppTourStep(
            id: 'schedule_calendar',
            key: _calendarTourKey,
            title: 'Pilih Tanggal',
            description:
                'Pilih hari pada kalender untuk melihat tugas yang tenggatnya jatuh pada tanggal itu.',
            alignment: ContentAlign.bottom,
          ),
          AppTourStep(
            id: 'schedule_tasks',
            key: _taskListTourKey,
            title: 'Tugas Terjadwal',
            description:
                'Daftar ini menampilkan tugas pada tanggal terpilih. Ketuk kartu untuk membuka detail dan lampirannya.',
            alignment: ContentAlign.top,
          ),
        ],
      ),
    );
  }

  // Get tasks for a specific date
  List<Task> _getTasksForDate(DateTime date) {
    return currentUserTasks.where((task) {
      if (!task.isValid()) return false;

      final taskDate = DateTime(
        task.deadline.year,
        task.deadline.month,
        task.deadline.day,
      );
      final selectedDate = DateTime(date.year, date.month, date.day);

      return taskDate.isAtSameMomentAs(selectedDate);
    }).toList();
  }

  // Get task color based on status and priority
  Color _getTaskColor(Task task) {
    if (task.isDone) {
      return Theme.of(context).colorScheme.secondary;
    } else if (task.isOverdue()) {
      return Theme.of(context).colorScheme.error;
    } else {
      switch (task.priority) {
        case 'Tinggi':
          return Theme.of(context).colorScheme.error;
        case 'Sedang':
          return Theme.of(context).colorScheme.secondary;
        case 'Rendah':
          return Theme.of(context).colorScheme.primary;
        default:
          return Theme.of(context).colorScheme.onSurfaceVariant;
      }
    }
  }

  // Create data source for SfCalendar
  TaskDataSource _getCalendarDataSource() {
    List<TaskAppointment> appointments = [];

    for (Task task in currentUserTasks) {
      if (task.isValid()) {
        appointments.add(
          TaskAppointment(
            task: task,
            startTime: task.deadline,
            endTime: task.deadline.add(const Duration(hours: 1)),
            subject: task.title,
            color: _getTaskColor(task),
            isAllDay: true,
          ),
        );
      }
    }

    return TaskDataSource(appointments);
  }

  // Build SfCalendar
  Widget _buildSfCalendar() {
    final scheme = Theme.of(context).colorScheme;
    return ThemedCard(
          key: _calendarTourKey,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Localizations.override(
              context: context,
              locale: const Locale('id', 'ID'),
              child: SfCalendar(
              view: CalendarView.month,
              controller: _calendarController,
              dataSource: _getCalendarDataSource(),
              monthViewSettings: MonthViewSettings(
                appointmentDisplayMode: MonthAppointmentDisplayMode.appointment,
                showAgenda: false,
                monthCellStyle: MonthCellStyle(
                  backgroundColor: scheme.surfaceContainerLow,
                  todayBackgroundColor: scheme.primaryContainer.withValues(
                    alpha: .45,
                  ),
                  leadingDatesBackgroundColor: scheme.surfaceContainerLow,
                  trailingDatesBackgroundColor: scheme.surfaceContainerLow,
                ),
                agendaItemHeight: 50,
                navigationDirection: MonthNavigationDirection.horizontal,
              ),
              headerStyle: CalendarHeaderStyle(
                textAlign: TextAlign.center,
                backgroundColor: scheme.primary.withValues(alpha: .08),
                textStyle: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              viewHeaderStyle: ViewHeaderStyle(
                backgroundColor: scheme.primary.withValues(alpha: .08),
                dayTextStyle: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              selectionDecoration: BoxDecoration(
                color: scheme.primary.withValues(
                  alpha: scheme.brightness == Brightness.dark ? .34 : .16,
                ),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: .55),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              todayHighlightColor: scheme.primary,
              cellBorderColor: scheme.outlineVariant.withValues(alpha: .65),
              onSelectionChanged: (CalendarSelectionDetails details) {
                if (details.date != null && mounted) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {
                        _selectedDate = details.date!;
                        _calendarController.selectedDate = details.date!;
                      });
                    }
                  });
                }
              },
              appointmentBuilder: (
                BuildContext context,
                CalendarAppointmentDetails details,
              ) {
                final TaskAppointment appointment = details.appointments.first;
                return Container(
                      margin: EdgeInsets.symmetric(
                        horizontal: 1,
                        vertical: 0.5,
                      ),
                      decoration: BoxDecoration(
                        color: appointment.color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Center(
                        child: Text(
                          appointment.task.title,
                          style: TextStyle(
                            color: scheme.brightness == Brightness.dark
                                ? scheme.onSurface
                                : scheme.onPrimary,
                            fontSize: 8,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 400.ms)
                    .scale(begin: const Offset(0.8, 0.8), duration: 300.ms);
              },
              //! FIX 2: Improved monthCellBuilder with proper state management
              monthCellBuilder: (
                BuildContext context,
                MonthCellDetails details,
              ) {
                final tasksForDate = _getTasksForDate(details.date);
                final now = DateTime.now();
                final today = DateTime(now.year, now.month, now.day);
                final cellDate = DateTime(
                  details.date.year,
                  details.date.month,
                  details.date.day,
                );
                final selectedDate = DateTime(
                  _selectedDate.year,
                  _selectedDate.month,
                  _selectedDate.day,
                );

                final isToday = cellDate.isAtSameMomentAs(today);
                final isSelected = cellDate.isAtSameMomentAs(selectedDate);
                final highlightedDateTextColor = scheme.onSurface;
                final isCurrentMonth =
                    details.date.month ==
                    _calendarController.displayDate!.month;

                return Container(
                      decoration: BoxDecoration(
                        color:
                            isSelected
                                ? scheme.primary.withValues(
                                  alpha: scheme.brightness == Brightness.dark
                                      ? .34
                                      : .16,
                                )
                                : isToday
                                ? scheme.primary.withValues(
                                  alpha: scheme.brightness == Brightness.dark
                                      ? .24
                                      : .10,
                                )
                                : Colors.transparent,
                        border:
                            isSelected
                                ? Border.all(
                                  color: scheme.primary.withValues(alpha: .55),
                                  width: 1.2,
                                )
                                : Border.all(
                                  color: scheme.outlineVariant.withValues(
                                    alpha: .55,
                                  ),
                                  width: 0.5,
                                ),
                        borderRadius:
                            isSelected ? BorderRadius.circular(4) : null,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                details.date.day.toString(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight:
                                      isToday || isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                  color: isSelected || isToday
                                      ? highlightedDateTextColor
                                      : isCurrentMonth
                                          ? scheme.onSurface
                                          : scheme.onSurfaceVariant.withValues(
                                              alpha: .45,
                                            ),
                                ),
                                overflow: TextOverflow.clip,
                              ),
                            ),
                            if (tasksForDate.isNotEmpty) ...[
                              SizedBox(height: 1),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children:
                                    tasksForDate.take(3).map((task) {
                                      return Container(
                                            width: 5,
                                            height: 5,
                                            margin: EdgeInsets.symmetric(
                                              horizontal: 0.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _getTaskColor(task),
                                              shape: BoxShape.circle,
                                            ),
                                          )
                                          .animate()
                                          .fadeIn(
                                            duration: 600.ms,
                                            delay:
                                                (tasksForDate.indexOf(task) *
                                                        100)
                                                    .ms,
                                          )
                                          .scale(
                                            begin: const Offset(0.5, 0.5),
                                            duration: 400.ms,
                                          );
                                    }).toList(),
                              ),
                              if (tasksForDate.length > 3)
                                Text(
                                      '+${tasksForDate.length - 3}',
                                      style: TextStyle(
                                        fontSize: 7,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    )
                                    .animate()
                                    .fadeIn(duration: 500.ms, delay: 300.ms)
                                    .slideY(begin: 0.5, duration: 400.ms),
                            ],
                          ],
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 300.ms)
                    .scale(
                      begin:
                          isSelected
                              ? const Offset(0.95, 0.95)
                              : const Offset(1.0, 1.0),
                      end: const Offset(1.0, 1.0),
                      duration: 200.ms,
                    );
              },
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 600.ms, delay: 150.ms)
        .slideY(begin: -0.2, duration: 800.ms, curve: Curves.easeOutBack)
        .shimmer(duration: 1500.ms, delay: 800.ms);
  }

  // Build task list for selected date using TaskCard - SCROLLABLE CONTAINER ONLY
  Widget _buildTaskList() {
    final tasks = _getTasksForDate(_selectedDate);
    final scheme = Theme.of(context).colorScheme;

    return ThemedCard(
          key: _taskListTourKey,
          margin: const EdgeInsets.only(left: 16, right: 16, bottom: 128),
          padding: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header - Fixed
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: .08),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                  border: Border(
                    bottom: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: .3),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: scheme.primary, size: 20)
                        .animate()
                        .fadeIn(duration: 400.ms)
                        .rotate(duration: 600.ms, delay: 200.ms),
                    SizedBox(width: 8),
                    Text(
                          'Tugas ${_formatDate(_selectedDate)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: scheme.onSurface,
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 500.ms, delay: 100.ms)
                        .slideX(begin: -0.3, duration: 600.ms),
                    const Spacer(),
                    Text(
                          '${tasks.length} tugas',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 500.ms, delay: 200.ms)
                        .slideX(begin: 0.3, duration: 600.ms),
                  ],
                ),
              ),

              // Scrollable Task List Content - Expanded to fill remaining space
              Expanded(
                child:
                    _isLoadingTasks && currentUserTasks.isEmpty
                        ? Center(
                          child: CircularProgressIndicator(
                            color: scheme.primary,
                          ),
                        )
                        : tasks.isEmpty
                        ? SizedBox.expand(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 28,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      color: scheme.primary.withValues(
                                        alpha: .12,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.calendar_month_rounded,
                                      size: 36,
                                      color: scheme.primary.withValues(
                                        alpha: .7,
                                      ),
                                    ),
                                  )
                                      .animate()
                                      .fadeIn(duration: 500.ms)
                                      .scale(
                                        begin: const Offset(.85, .85),
                                        duration: 500.ms,
                                      ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'Tidak ada tugas',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: scheme.onSurface,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Pilih tanggal lain atau tambahkan tugas baru.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                        : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(0, 8, 0, 128),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: tasks.length,
                          itemBuilder: (context, index) {
                            final task = tasks[index];
                            return Padding(
                              padding: EdgeInsets.only(bottom: 4),
                              child: TaskCard(
                                    task: task,
                                    enableSwipe: false,
                                    onDelete: () {
                                      _showDeleteConfirmation(task);
                                    },
                                    onTap: () async {
                                      final result = await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (context) => TaskDetailPage(
                                                task: task,
                                                onTaskUpdated: () {
                                                  WidgetsBinding.instance
                                                      .addPostFrameCallback((
                                                        _,
                                                      ) {
                                                        if (mounted) {
                                                          _refreshData();
                                                        }
                                                      });
                                                },
                                              ),
                                        ),
                                      );
                                      if (result == true) {
                                        WidgetsBinding.instance
                                            .addPostFrameCallback((_) {
                                              if (mounted) {
                                                _refreshData();
                                              }
                                            });
                                      }
                                    },
                                  )
                                  .animate()
                                  .fadeIn(
                                    duration: 600.ms,
                                    delay: (index * 100).ms,
                                  )
                                  .slideX(
                                    begin: index % 2 == 0 ? -0.5 : 0.5,
                                    duration: 500.ms,
                                    delay: (index * 100).ms,
                                  )
                                  .scale(
                                    begin: const Offset(0.9, 0.9),
                                    duration: 400.ms,
                                    delay: (index * 100 + 200).ms,
                                  ),
                            );
                          },
                        ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(delay: 250.ms, duration: 700.ms)
        .slideY(begin: 0.3, duration: 800.ms, curve: Curves.easeOutCubic)
        .scale(
          begin: const Offset(0.95, 0.95),
          duration: 600.ms,
          delay: 300.ms,
        );
  }

  // Show delete confirmation dialog
  void _showDeleteConfirmation(Task task) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final scheme = theme.colorScheme;
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: ThemedCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: scheme.error.withValues(alpha: .14), borderRadius: BorderRadius.circular(14)), child: Icon(Icons.delete_outline_rounded, color: scheme.error)),
              const SizedBox(height: 16),
              Text('Hapus tugas?', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: scheme.onSurface)),
              const SizedBox(height: 8),
              Text('Tugas "${task.title}" akan dihapus. Tindakan ini tidak dapat dibatalkan.', style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
                  onPressed: () {
                    deleteTask(task.id);
                    _refreshData();
                    Navigator.pop(dialogContext);
                    NotificationHelper.showSuccess(context: context, message: 'Tugas "${task.title}" berhasil dihapus.');
                  },
                  child: const Text('Hapus'),
                ),
              ]),
            ]),
          ),
        );
      },
    );
  }

  // Build quick stats
  Widget _buildQuickStats() {
    final stats = getTaskStatistics();

    return ThemedCard(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('Total', stats['total'] ?? 0, Icons.assignment),
              _buildStatItem(
                'Selesai',
                stats['completed'] ?? 0,
                Icons.check_circle,
              ),
              _buildStatItem('Tertunda', stats['pending'] ?? 0, Icons.pending),
              _buildStatItem('Hari Ini', stats['today'] ?? 0, Icons.today),
            ],
          ),
        )
        .animate()
        .fadeIn(delay: 50.ms, duration: 800.ms)
        .slideY(begin: -0.3, duration: 900.ms, curve: Curves.easeOutBack)
        .scale(begin: const Offset(0.9, 0.9), duration: 700.ms, delay: 100.ms);
  }

  Widget _buildStatItem(String label, int value, IconData icon) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: scheme.primary, size: 20),
        ),
        SizedBox(height: 4),
        Text(
              value.toString(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            )
            .animate()
            .fadeIn(duration: 700.ms, delay: 200.ms)
            .slideY(begin: 0.5, duration: 600.ms)
            .then(),
        Text(
              label,
              style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
            )
            .animate()
            .fadeIn(duration: 600.ms, delay: 400.ms)
            .slideY(begin: 0.3, duration: 500.ms),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: ThemedScaffoldBackground(
        child: SafeArea(
        bottom: false,
        child: Column(
        children: [
          // Fixed top section
          SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 14),
                    _buildQuickStats(),
                    const SizedBox(height: 14),
                    _buildSfCalendar(),
                  ],
                ),
              )
              .animate()
              .fadeIn(duration: 500.ms)
              .slideY(begin: -0.1, duration: 700.ms),
          const SizedBox(height: 14),
          // Task card stays above the bottom navigation capsule.
          Expanded(
            child: _buildTaskList()
                .animate()
                .fadeIn(duration: 600.ms, delay: 300.ms)
                .slideY(
                  begin: 0.2,
                  duration: 800.ms,
                  curve: Curves.easeOutCubic,
                ),
          ),
        ],
        ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const days = [
      'Minggu',
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
    ];

    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));

    if (date.day == today.day &&
        date.month == today.month &&
        date.year == today.year) {
      return 'Hari Ini';
    } else if (date.day == tomorrow.day &&
        date.month == tomorrow.month &&
        date.year == tomorrow.year) {
      return 'Besok';
    } else if (date.day == yesterday.day &&
        date.month == yesterday.month &&
        date.year == yesterday.year) {
      return 'Kemarin';
    } else {
      return '${days[date.weekday % 7]}, ${date.day}/${date.month}';
    }
  }
}

// Custom appointment class for tasks
class TaskAppointment extends Appointment {
  final Task task;

  TaskAppointment({
    required this.task,
    required super.startTime,
    required super.endTime,
    required super.subject,
    required super.color,
    super.isAllDay,
  });
}

// Custom data source for SfCalendar
class TaskDataSource extends CalendarDataSource {
  TaskDataSource(List<TaskAppointment> source) {
    appointments = source;
  }

  @override
  DateTime getStartTime(int index) {
    return appointments![index].startTime;
  }

  @override
  DateTime getEndTime(int index) {
    return appointments![index].endTime;
  }

  @override
  String getSubject(int index) {
    return appointments![index].subject;
  }

  @override
  Color getColor(int index) {
    return appointments![index].color;
  }

  @override
  bool isAllDay(int index) {
    return appointments![index].isAllDay;
  }
}
