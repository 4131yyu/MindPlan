import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utility/task_card.dart';
import '../utility/deadline_remaining_text.dart';
import '../utility/task_data.dart';
import '../utility/task_model.dart';
import '../utility/notification.dart';
import '../utility/reminder_service.dart';
import '../utility/app_tour_service.dart';
import 'category_page.dart';
import 'settings_page.dart';
import 'Task_detail_Page.dart';
import '../utility/themed_surface.dart';

class HomePage extends StatefulWidget {
  final ValueChanged<int>? onNavigate;
  final GlobalKey navigationTourKey;
  final GlobalKey addTaskTourKey;

  const HomePage({
    super.key,
    this.onNavigate,
    required this.navigationTourKey,
    required this.addTaskTourKey,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  final GlobalKey _menuButtonKey = GlobalKey();
  final GlobalKey _focusTaskTourKey = GlobalKey();
  late final AnimationController _menuAnimationController;
  OverlayEntry? _menuOverlayEntry;
  bool _isLoadingTasks = currentUserTasks.isEmpty;
  bool _taskLoadFailed = false;
  bool _permissionRequestComplete = false;
  bool _homeTourStarted = false;
  Timer? _taskLoadTimeout;
  Task? _lastDeletedTask;
  int? _lastDeletedIndex;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _menuAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 200),
    );
    taskDataRevision.addListener(_handleTaskDataChanged);
    if (_isLoadingTasks) _startTaskLoadTimeout();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_requestPermissionsThenStartTour());
      _syncCurrentTaskReminders();
    });
  }

  Future<void> _requestPermissionsThenStartTour() async {
    try {
      await ReminderService.instance.requestPermissions(context: context);
    } catch (error) {
      debugPrint('Permintaan izin awal gagal: $error');
    }
    if (!mounted) return;
    _permissionRequestComplete = true;
    _maybeStartHomeTour();
  }

  void _maybeStartHomeTour() {
    if (!mounted ||
        !_permissionRequestComplete ||
        _isLoadingTasks ||
        _taskLoadFailed ||
        _homeTourStarted ||
        _menuButtonKey.currentContext == null ||
        _focusTaskTourKey.currentContext == null ||
        widget.navigationTourKey.currentContext == null ||
        widget.addTaskTourKey.currentContext == null) {
      return;
    }
    _homeTourStarted = true;
    unawaited(
      AppTourService.startIfNeeded(
        context: context,
        page: AppTourService.home,
        steps: [
          AppTourStep(
            id: 'home_header',
            key: _menuButtonKey,
            title: 'Aksi Beranda',
            description:
                'Buka menu untuk mengelola kategori, pengaturan, dan profil.',
          ),
          AppTourStep(
            id: 'home_focus',
            key: _focusTaskTourKey,
            title: 'Tugas Fokus',
            description:
                'Lihat tugas aktif yang perlu diprioritaskan beserta tenggatnya.',
          ),
          AppTourStep(
            id: 'home_navigation',
            key: widget.navigationTourKey,
            title: 'Navigasi Utama',
            description:
                'Pindah antara Beranda, Tugas, Jadwal, dan Statistik dari sini.',
            alignment: ContentAlign.top,
          ),
          AppTourStep(
            id: 'home_add_task',
            key: widget.addTaskTourKey,
            title: 'Tambah Tugas',
            description: 'Gunakan tombol plus untuk mencatat tugas baru.',
            alignment: ContentAlign.top,
          ),
        ],
      ),
    );
  }

  Future<void> refresh() async {
    if (currentUserTasks.isEmpty && mounted) {
      setState(() {
        _isLoadingTasks = true;
        _taskLoadFailed = false;
      });
      _startTaskLoadTimeout();
    }
    try {
      await refreshCurrentUserTasks().timeout(const Duration(seconds: 12));
    } catch (_) {
      if (mounted && currentUserTasks.isEmpty) {
        setState(() => _taskLoadFailed = true);
      }
    } finally {
      _taskLoadTimeout?.cancel();
      if (mounted) {
        setState(() => _isLoadingTasks = false);
        _maybeStartHomeTour();
      }
    }
  }

  void _startTaskLoadTimeout() {
    _taskLoadTimeout?.cancel();
    _taskLoadTimeout = Timer(const Duration(seconds: 12), () {
      if (!mounted || currentUserTasks.isNotEmpty || !_isLoadingTasks) return;
      setState(() {
        _isLoadingTasks = false;
        _taskLoadFailed = true;
      });
    });
  }

  void _handleTaskDataChanged() {
    if (!mounted) return;
    _taskLoadTimeout?.cancel();
    setState(() {
      _isLoadingTasks = false;
      _taskLoadFailed = false;
    });
    _maybeStartHomeTour();
    _syncCurrentTaskReminders();
  }

  @override
  void dispose() {
    taskDataRevision.removeListener(_handleTaskDataChanged);
    _taskLoadTimeout?.cancel();
    _menuOverlayEntry?.remove();
    _menuAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final stats = getTaskStatistics();
    final scheme = Theme.of(context).colorScheme;

    return ThemedScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        appBar: AppBar(
          // AppBar already accounts for the status bar when primary is true.
          toolbarHeight: 64,
          flexibleSpace: ThemedFloatingSurface(
            padding: EdgeInsets.zero,
            borderRadius: 0,
            borderRadiusGeometry: const BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
            child: const SizedBox.expand(),
          ),
          title: Row(
            children: [
              Container(
                // padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/icons/1024.png',
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MindPlan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kelola tugasmu hari ini',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          centerTitle: false,
          backgroundColor: Colors.transparent,
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          actions: [
            ThemedFloatingSurface(
              margin: const EdgeInsets.only(right: 12),
              padding: EdgeInsets.zero,
              borderRadius: 14,
              child: IconButton(
                key: _menuButtonKey,
                icon: const Icon(Icons.menu),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: scheme.onSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _showQuickMenu,
                tooltip: 'Buka menu',
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  ThemedFloatingSurface(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    padding: EdgeInsets.zero,
                    borderRadius: 20,
                    child: _DashboardHeader(stats: stats),
                  ),
                  Expanded(child: _buildTaskList()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskList() {
    final allTasks = currentUserTasks.where((task) => task.isValid()).toList();
    if (_isLoadingTasks && allTasks.isEmpty) {
      return Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }
    if (_taskLoadFailed && allTasks.isEmpty) return _buildTaskLoadErrorState();

    final activeTasks =
        allTasks.where((task) => !task.isDone).toList()
          ..sort((a, b) => a.deadline.compareTo(b.deadline));
    final overdueTasks = activeTasks.where((task) => task.isOverdue()).toList();
    final focusTask =
        overdueTasks.isNotEmpty
            ? overdueTasks.reduce(
              (first, second) =>
                  first.deadline.isAfter(second.deadline) ? first : second,
            )
            : activeTasks.where((task) => !task.isOverdue()).firstOrNull;
    final tasks = activeTasks;
    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 144),
        children: [
          Padding(
            key: _focusTaskTourKey,
            padding: EdgeInsets.zero,
            child: _FocusTaskCard(
              task: focusTask,
              onOpen: focusTask == null ? null : () => _openTask(focusTask),
            ),
          ),
          const SizedBox(height: 14),
          ThemedCard(
            borderRadius: 20,
            padding: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
                  child: Row(
                    children: [
                      Icon(Icons.schedule_rounded, color: scheme.primary),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Tugas Terdekat',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      TextButton(
                        onPressed: () => widget.onNavigate?.call(1),
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.primary,
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Lihat Semua'),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 250,
                  child:
                      tasks.isEmpty
                          ? _NearbyTasksEmptyState(
                            hasAnyTasks: allTasks.isNotEmpty,
                          )
                          : ListView.builder(
                            primary: false,
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            itemCount: tasks.length,
                            itemBuilder: (context, index) {
                              final task = tasks[index];
                              return TaskCard(
                                task: task,
                                onTap: () => _openTask(task),
                                onDelete: () => _confirmDelete(task),
                                onToggle: (_) => _toggleTask(task),
                                onSwipeRight: () => _toggleTask(task),
                                onSwipeLeft: () => _confirmDelete(task),
                              );
                            },
                          ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskLoadErrorState() {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ThemedCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 36, color: scheme.primary),
              const SizedBox(height: 12),
              Text(
                'Tugas belum dapat dimuat',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Periksa koneksi internet, lalu coba muat ulang.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: refresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    await refresh();
  }

  void _showQuickMenu() {
    if (_menuOverlayEntry != null) {
      _closeQuickMenu();
      return;
    }

    final anchorContext = _menuButtonKey.currentContext;
    if (anchorContext == null) return;
    final anchorObject = anchorContext.findRenderObject();
    final overlayObject = Overlay.of(context).context.findRenderObject();
    if (anchorObject is! RenderBox || overlayObject is! RenderBox) return;

    final anchorBottomRight = overlayObject.globalToLocal(
      anchorObject.localToGlobal(anchorObject.size.bottomRight(Offset.zero)),
    );
    final right =
        (overlayObject.size.width - anchorBottomRight.dx)
            .clamp(8.0, overlayObject.size.width - 272.0)
            .toDouble();
    final top = anchorBottomRight.dy + 8;

    _menuOverlayEntry = OverlayEntry(
      builder:
          (overlayContext) => Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _closeQuickMenu,
                  child: const SizedBox.expand(),
                ),
              ),
              Positioned(
                right: right,
                top: top,
                width: 264,
                child: AnimatedBuilder(
                  animation: _menuAnimationController,
                  builder:
                      (context, child) => Opacity(
                        opacity: _menuAnimationController.value,
                        child: Transform.translate(
                          offset: Offset(
                            0,
                            -10 * (1 - _menuAnimationController.value),
                          ),
                          child: Transform.scale(
                            scale: 0.96 + 0.04 * _menuAnimationController.value,
                            alignment: Alignment.topLeft,
                            child: child,
                          ),
                        ),
                      ),
                  child: _buildQuickMenuSurface(
                    overlayContext,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                          child: Row(
                            children: [
                              ClipOval(
                                child: Image.asset(
                                  'assets/icons/MindPlan_logo_circle.png',
                                  width: 26,
                                  height: 26,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Pintasan',
                                style: Theme.of(overlayContext)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        _buildQuickMenuItem(
                          index: 0,
                          icon: Icons.person_outline,
                          title: 'Profil',
                          onTap: () {
                            _closeQuickMenu();
                            Navigator.pushNamed(context, '/profile');
                          },
                        ),
                        _buildQuickMenuItem(
                          index: 1,
                          icon: Icons.category_outlined,
                          title: 'Kategori tugas',
                          onTap: () {
                            _closeQuickMenu();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => CategoryPage(),
                              ),
                            );
                          },
                        ),
                        _buildQuickMenuItem(
                          index: 2,
                          icon: Icons.settings_outlined,
                          title: 'Pengaturan',
                          onTap: () {
                            _closeQuickMenu();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SettingsPage(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
    );
    Overlay.of(context).insert(_menuOverlayEntry!);
    _menuAnimationController.forward(from: 0);
  }

  Widget _buildQuickMenuSurface(BuildContext context, {required Widget child}) {
    final content = Material(
      color: Colors.transparent,
      elevation: 0,
      child: child,
    );

    final surface = ThemedCard(padding: EdgeInsets.zero, child: content);

    return PopupMenuTheme(
      data: const PopupMenuThemeData(color: Colors.transparent),
      child: surface,
    );
  }

  Widget _buildQuickMenuItem({
    required int index,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? foregroundColor,
  }) {
    final start = index * 0.14;
    final itemAnimation = CurvedAnimation(
      parent: _menuAnimationController,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: itemAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-0.08, 0),
          end: Offset.zero,
        ).animate(itemAnimation),
        child: ListTile(
          leading: Icon(icon, color: foregroundColor),
          title: Text(
            title,
            style:
                foregroundColor == null
                    ? null
                    : TextStyle(color: foregroundColor),
          ),
          dense: true,
          onTap: onTap,
        ),
      ),
    );
  }

  void _closeQuickMenu() {
    if (_menuOverlayEntry == null) return;
    _menuAnimationController.reverse().then((_) {
      _menuOverlayEntry?.remove();
      _menuOverlayEntry = null;
    });
  }

  Future<void> _openTask(Task task) async {
    final changed = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => TaskDetailPage(task: task)));
    if (changed == true && mounted) setState(() {});
  }

  void _toggleTask(Task task) {
    if (!toggleTaskStatus(task.id) || !mounted) return;
    setState(() {});
    _syncTaskReminder(task);
    NotificationHelper.showInfo(
      context: context,
      message: task.isDone ? 'Tugas ditandai selesai' : 'Tugas dibuka kembali',
    );
  }

  void _confirmDelete(Task task) {
    showDialog<void>(
      context: context,
      builder:
          (dialogContext) => ThemedAlertDialog(
            title: const Text('Hapus tugas?'),
            content: Text('Tugas “${task.title}” akan dihapus.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB96C72),
                ),
                onPressed: () {
                  Navigator.pop(dialogContext);
                  _deleteTask(task);
                },
                child: const Text('Hapus'),
              ),
            ],
          ),
    );
  }

  Future<void> _deleteTask(Task task) async {
    _lastDeletedTask = task;
    _lastDeletedIndex = currentUserTasks.indexOf(task);
    if (!deleteTask(task.id) || !mounted) return;
    setState(() {});
    try {
      await ReminderService.instance.cancelTaskReminder(task.id);
    } catch (error) {
      debugPrint('Gagal membatalkan pengingat tugas: $error');
    }
    if (!mounted) return;
    NotificationHelper.showInfo(
      context: context,
      title: 'Tugas dihapus',
      message: 'Tugas "${task.title}" dihapus dari daftar.',
      duration: const Duration(seconds: 5),
      actionLabel: 'BATAL',
      onAction: _undoDelete,
    );
  }

  Future<void> _undoDelete() async {
    final task = _lastDeletedTask;
    final index = _lastDeletedIndex;
    if (task == null || !restoreTask(task, index: index) || !mounted) return;
    setState(() {});
    _lastDeletedTask = null;
    _lastDeletedIndex = null;
    await _syncTaskReminder(task);
  }

  Future<void> _syncCurrentTaskReminders() async {
    await ReminderService.instance.rescheduleTasks(currentUserTasks);
  }

  Future<void> _syncTaskReminder(Task task, {bool? enabled}) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final remindersEnabled =
          enabled ??
          (preferences.getBool(taskRemindersEnabledPreferenceKey) ?? true);
      await ReminderService.instance.scheduleTaskReminder(
        taskId: task.id,
        title: task.title,
        deadline: task.deadline,
        reminderAt: task.reminderAt,
        reminderOffsetMinutes: task.effectiveReminderMinutesBefore,
        enabled: remindersEnabled,
        isCompleted: task.isDone,
      );
    } catch (error) {
      debugPrint('Gagal menyinkronkan pengingat tugas: $error');
    }
  }
}

class _NearbyTasksEmptyState extends StatelessWidget {
  const _NearbyTasksEmptyState({required this.hasAnyTasks});

  final bool hasAnyTasks;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.assignment_outlined,
                color: scheme.primary.withValues(alpha: .8),
                size: 28,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              hasAnyTasks ? 'Tidak ada tugas aktif' : 'Belum ada tugas',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              hasAnyTasks
                  ? 'Semua tugas aktif akan muncul di sini.'
                  : 'Tambahkan tugas untuk mulai merencanakan harimu.',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusTaskCard extends StatelessWidget {
  const _FocusTaskCard({required this.task, required this.onOpen});

  final Task? task;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isOverdue = task?.isOverdue() ?? false;
    return ThemedCard(
      color:
          isOverdue
              ? scheme.errorContainer.withValues(alpha: .22)
              : scheme.primaryContainer.withValues(alpha: .32),
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOverdue ? Icons.warning_amber_rounded : Icons.bolt_rounded,
                color: isOverdue ? scheme.error : scheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Perlu Segera Dikerjakan',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (isOverdue)
                Text(
                  'Terlambat',
                  style: TextStyle(
                    color: scheme.error,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (task == null)
            Text(
              'Belum ada tugas aktif. Tambahkan tugas agar semuanya tetap terarah.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            )
          else ...[
            Text(
              task!.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (task!.description.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                task!.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: isOverdue ? scheme.error : scheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: DeadlineRemainingText(
                    deadline: task!.deadline,
                    isCompleted: task!.isDone,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                  label: const Text('Detail'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DashboardHeader extends StatefulWidget {
  final Map<String, int> stats;

  const _DashboardHeader({required this.stats});

  @override
  State<_DashboardHeader> createState() => _DashboardHeaderState();
}

class _DashboardHeaderState extends State<_DashboardHeader> {
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _profileStream;
  String? _streamUserId;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userId = user?.uid;
    if (userId != _streamUserId) {
      _streamUserId = userId;
      _profileStream =
          userId == null
              ? null
              : FirebaseFirestore.instance
                  .collection('users')
                  .doc(userId)
                  .snapshots();
    }
    final fallback = _fallbackUsername(user);
    final stream = _profileStream;
    if (stream == null) return _buildContent(context, fallback);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('Stream profil berhenti: ${snapshot.error}');
          return _buildContent(context, fallback);
        }
        final storedUsername =
            snapshot.data?.data()?['username']?.toString().trim();
        final displayUsername =
            storedUsername != null && storedUsername.isNotEmpty
                ? storedUsername
                : fallback;
        return _buildContent(context, displayUsername);
      },
    );
  }

  String _fallbackUsername(User? user) {
    final displayName = user?.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;
    final email = user?.email?.trim() ?? '';
    final emailName = email.contains('@') ? email.split('@').first.trim() : '';
    if (emailName.isNotEmpty) return emailName;
    return 'Selamat datang';
  }

  Widget _buildContent(BuildContext context, String displayUsername) {
    final formatter = DateFormat('EEEE, dd MMMM', 'id_ID');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Halo, $displayUsername',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            formatter.format(DateTime.now()),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Total',
                  value: widget.stats['total'] ?? 0,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Selesai',
                  value: widget.stats['completed'] ?? 0,
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Hari ini',
                  value: widget.stats['today'] ?? 0,
                  color: Theme.of(context).colorScheme.tertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 22,
              color: color,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
