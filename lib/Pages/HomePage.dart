import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utility/task_card.dart';
import '../utility/task_data.dart';
import '../utility/task_model.dart';
import '../utility/user_session.dart';
import '../utility/notification.dart';
import '../utility/reminder_service.dart';
import '../utility/app_theme.dart';
import 'category_page.dart';
import 'settings_page.dart';
import 'Task_detail_Page.dart';
import '../utility/themed_surface.dart';

class HomePage extends StatefulWidget {
  final ValueChanged<int>? onNavigate;

  const HomePage({super.key, this.onNavigate});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _menuButtonKey = GlobalKey();
  late final TabController _tabController;
  late final AnimationController _menuAnimationController;
  OverlayEntry? _menuOverlayEntry;
  String _searchQuery = '';
  String _priority = 'Semua';
  TaskSort _sort = TaskSort.deadline;
  int _tabIndex = 0;
  Task? _lastDeletedTask;
  int? _lastDeletedIndex;
  static const _filterStatusKey = 'mindplan.home.filter_status.v1';
  static const _filterPriorityKey = 'mindplan.home.filter_priority.v1';
  static const _sortByKey = 'mindplan.home.sort_by.v1';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _menuAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) {
        final nextIndex = _tabController.index;
        if (_tabIndex == nextIndex) return;
        setState(() => _tabIndex = nextIndex);
        unawaited(
          SharedPreferences.getInstance().then(
            (preferences) => preferences.setInt(_filterStatusKey, nextIndex),
          ),
        );
      }
    });
    _loadHomePreferences();
    taskDataRevision.addListener(_handleTaskDataChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncCurrentTaskReminders();
    });
  }

  Future<void> _loadHomePreferences() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    final savedStatus = preferences.getInt(_filterStatusKey) ?? 0;
    final safeStatus = savedStatus
        .clamp(0, _tabController.length - 1)
        .toInt();
    final savedPriority = preferences.getString(_filterPriorityKey) ?? 'Semua';
    const validPriorities = {'Semua', 'Tinggi', 'Sedang', 'Rendah'};
    final savedSort = TaskSort.values.where(
      (value) => value.name == preferences.getString(_sortByKey),
    );
    setState(() {
      _tabIndex = safeStatus;
      _priority = validPriorities.contains(savedPriority) ? savedPriority : 'Semua';
      _sort = savedSort.isEmpty ? TaskSort.deadline : savedSort.first;
      _tabController.index = safeStatus;
    });
  }

  Future<void> _setPriority(String value) async {
    setState(() => _priority = value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_filterPriorityKey, value);
  }

  Future<void> _setSort(TaskSort value) async {
    setState(() => _sort = value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_sortByKey, value.name);
  }

  Future<void> refresh() async {
    await refreshCurrentUserTasks();
    if (mounted) setState(() {});
  }

  void _handleTaskDataChanged() {
    if (!mounted) return;
    setState(() {});
    _syncCurrentTaskReminders();
  }

  @override
  void dispose() {
    taskDataRevision.removeListener(_handleTaskDataChanged);
    _menuOverlayEntry?.remove();
    _menuAnimationController.dispose();
    _tabController.dispose();
    _searchController.dispose();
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
        toolbarHeight:
            48 + 2 * (MediaQuery.of(context).padding.top + 16.0),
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(78),
          child: ThemedFloatingSurface(
            margin: const EdgeInsets.fromLTRB(12, 14, 12, 16),
            padding: EdgeInsets.zero,
            borderRadius: 24,
            child: ClipRRect(
              clipBehavior: Clip.hardEdge,
              borderRadius: BorderRadius.circular(24),
              child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              indicator: BoxDecoration(
                color:
                    scheme.brightness == Brightness.dark
                        ? scheme.primary.withValues(alpha: .22)
                        : scheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              labelColor:
                  scheme.brightness == Brightness.dark
                      ? scheme.primary
                      : scheme.onPrimaryContainer,
              unselectedLabelColor: scheme.onSurfaceVariant,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
              tabs: const [
                Tab(text: 'Semua'),
                Tab(text: 'Belum selesai'),
                Tab(text: 'Selesai'),
                Tab(text: 'Hari ini'),
                Tab(text: 'Terlambat'),
              ],
              ),
            ),
          ),
        ),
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
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ThemedFloatingSurface(
                    padding: EdgeInsets.zero,
                    borderRadius: 14,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _searchQuery = value),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Cari judul, deskripsi, atau mata kuliah',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon:
                            _searchQuery.isEmpty
                                ? null
                                : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  icon: const Icon(Icons.clear),
                                ),
                        filled: false,
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ThemedFloatingSurface(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding: EdgeInsets.zero,
                  borderRadius: 24,
                  child: ClipRRect(
                    clipBehavior: Clip.hardEdge,
                    borderRadius: BorderRadius.circular(24),
                    child: _FilterBar(
                      priority: _priority,
                      sort: _sort,
                      onPriorityChanged: _setPriority,
                      onSortChanged: _setSort,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
    final tasks = _visibleTasks();
    if (tasks.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 110),
          children: [
            const SizedBox(height: 90),
            Icon(
              Icons.assignment_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'Tidak ada tugas yang cocok.\nTekan tombol + untuk membuat tugas baru.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 720;
          if (wide) {
            // Two-column grid for wide screens
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 400,
                crossAxisSpacing: 12,
                mainAxisSpacing: 4,
                childAspectRatio: 2.5,
              ),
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
            );
          }
          // Single column ListView for mobile - adaptive height
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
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
          );
        },
      ),
    );
  }

  List<Task> _visibleTasks() {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    final tasks =
        currentUserTasks.where((task) {
          if (!task.isValid()) return false;
          final matchesTab = switch (_tabIndex) {
            0 => true,
            1 => !task.isDone,
            2 => task.isDone,
            3 => task.isToday(),
            _ => task.isOverdue(),
          };
          final matchesPriority =
              _priority == 'Semua' || task.priority == _priority;
          final searchable =
              '${task.title} ${task.description} ${task.category}'
                  .toLowerCase();
          return matchesTab &&
              matchesPriority &&
              searchable.contains(normalizedQuery);
        }).toList();

    tasks.sort((first, second) {
      return switch (_sort) {
        TaskSort.deadline => first.deadline.compareTo(second.deadline),
        TaskSort.priority => second.getPriorityLevel().compareTo(
          first.getPriorityLevel(),
        ),
        TaskSort.title => first.title.toLowerCase().compareTo(
          second.title.toLowerCase(),
        ),
      };
    });
    return tasks;
  }

  Future<void> _refresh() async {
    if (mounted) setState(() {});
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
                        const Divider(height: 1),
                        _buildQuickMenuItem(
                          index: 3,
                          icon: Icons.logout_rounded,
                          title: 'Keluar',
                          onTap: () {
                            _closeQuickMenu();
                            _showLogoutConfirmation();
                          },
                          foregroundColor:
                              Theme.of(overlayContext).colorScheme.error,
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

  Widget _buildQuickMenuSurface(
    BuildContext context, {
    required Widget child,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final style = AppTheme.uiStyle.value;
    final content = Material(
      color: Colors.transparent,
      elevation: 0,
      child: child,
    );

    final Widget surface;
    if (style == AppUiStyle.glassmorphism) {
      final isDark = scheme.brightness == Brightness.dark;
      const radius = 20.0;
      surface = ClipRRect(
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: isDark ? .78 : .72),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? .18 : .6),
                width: 1,
              ),
            ),
            child: content,
          ),
        ),
      );
    } else {
      surface = ThemedCard(
        padding: EdgeInsets.zero,
        borderRadius: 16,
        child: content,
      );
    }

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

  Future<void> _showLogoutConfirmation() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Konfirmasi keluar'),
            content: const Text('Apakah Anda yakin ingin keluar dari akun?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      Theme.of(dialogContext).colorScheme.errorContainer,
                  foregroundColor:
                      Theme.of(dialogContext).colorScheme.onErrorContainer,
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Keluar'),
              ),
            ],
          ),
    );
    if (shouldLogout != true || !mounted) return;
    await UserSession.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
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
          (dialogContext) => AlertDialog(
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
      await ReminderService.instance.cancelTaskReminder(
        task.reminderNotificationId,
      );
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
    final preferences = await SharedPreferences.getInstance();
    final enabled =
        preferences.getBool(taskRemindersEnabledPreferenceKey) ?? true;
    for (final task in currentUserTasks) {
      await _syncTaskReminder(task, enabled: enabled);
    }
  }

  Future<void> _syncTaskReminder(Task task, {bool? enabled}) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final remindersEnabled =
          enabled ??
          (preferences.getBool(taskRemindersEnabledPreferenceKey) ?? true);
      final minutesBefore = task.effectiveReminderMinutesBefore;
      if (!remindersEnabled || task.isDone || minutesBefore == null) {
        await ReminderService.instance.cancelTaskReminder(
          task.reminderNotificationId,
        );
        return;
      }
      await ReminderService.instance.scheduleTaskReminder(
        id: task.reminderNotificationId,
        title: task.title,
        deadline: task.deadline,
        reminderOffsetMinutes: minutesBefore,
      );
    } catch (error) {
      debugPrint('Gagal menyinkronkan pengingat tugas: $error');
    }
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
      _profileStream = userId == null
          ? null
          : FirebaseFirestore.instance.collection('users').doc(userId).snapshots();
    }
    final fallback = _fallbackUsername(user);
    final stream = _profileStream;
    if (stream == null) return _buildContent(context, fallback);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final storedUsername = snapshot.data?.data()?['username']
            ?.toString()
            .trim();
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
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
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

enum TaskSort { deadline, priority, title }

class _SortMenuSurface extends StatelessWidget {
  final Widget child;

  const _SortMenuSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh.withValues(alpha: .96),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.primary.withValues(alpha: .24),
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: .18),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: SingleChildScrollView(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterBar extends StatefulWidget {
  final String priority;
  final TaskSort sort;
  final ValueChanged<String> onPriorityChanged;
  final ValueChanged<TaskSort> onSortChanged;

  const _FilterBar({
    required this.priority,
    required this.sort,
    required this.onPriorityChanged,
    required this.onSortChanged,
  });

  @override
  State<_FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<_FilterBar>
    with SingleTickerProviderStateMixin {
  final LayerLink _sortMenuLink = LayerLink();
  late final AnimationController _sortMenuController;
  OverlayEntry? _sortMenuEntry;

  @override
  void initState() {
    super.initState();
    _sortMenuController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      reverseDuration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _sortMenuEntry?.remove();
    _sortMenuController.dispose();
    super.dispose();
  }

  void _toggleSortMenu() {
    if (_sortMenuEntry != null) {
      _closeSortMenu();
      return;
    }
    final overlay = Overlay.of(context);
    _sortMenuEntry = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeSortMenu,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _sortMenuLink,
              showWhenUnlinked: false,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              offset: const Offset(0, 8),
              child: Material(
                color: Colors.transparent,
                child: AnimatedBuilder(
                  animation: _sortMenuController,
                  builder: (context, child) => Opacity(
                    opacity: _sortMenuController.value,
                    child: Transform.translate(
                      offset: Offset(
                        0,
                        -10 * (1 - _sortMenuController.value),
                      ),
                      child: Transform.scale(
                        scale: .96 + .04 * _sortMenuController.value,
                        alignment: Alignment.topRight,
                        child: child,
                      ),
                    ),
                  ),
                  child: _SortMenuSurface(
                      child: SizedBox(
                        width: (MediaQuery.sizeOf(overlayContext).width - 32)
                            .clamp(0.0, 224.0)
                            .toDouble(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildSortOption(
                              overlayContext,
                              TaskSort.deadline,
                              'Urutkan deadline',
                            ),
                            _buildSortOption(
                              overlayContext,
                              TaskSort.priority,
                              'Urutkan prioritas',
                            ),
                            _buildSortOption(
                              overlayContext,
                              TaskSort.title,
                              'Urutkan judul',
                            ),
                          ],
                        ),
                      ),
                  ),
                  ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_sortMenuEntry!);
    _sortMenuController.forward(from: 0);
  }

  Widget _buildSortOption(
    BuildContext context,
    TaskSort value,
    String label,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final selected = widget.sort == value;
    return InkWell(
      onTap: () {
        _closeSortMenu();
        widget.onSortChanged(value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? scheme.primary : scheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (selected) Icon(Icons.check_rounded, color: scheme.primary, size: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _closeSortMenu() async {
    final entry = _sortMenuEntry;
    if (entry == null) return;
    await _sortMenuController.reverse();
    entry.remove();
    if (identical(_sortMenuEntry, entry)) _sortMenuEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    const priorities = ['Semua', 'Tinggi', 'Sedang', 'Rendah'];
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Row(
        children: [
          ...priorities.map(
            (value) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(value),
                selected: widget.priority == value,
                selectedColor:
                    isDark
                        ? scheme.primary.withValues(alpha: .22)
                        : scheme.primaryContainer,
                labelStyle: TextStyle(
                  color:
                      widget.priority == value
                          ? (isDark ? scheme.primary : scheme.onPrimaryContainer)
                          : scheme.onSurfaceVariant,
                  fontWeight:
                    widget.priority == value ? FontWeight.w700 : FontWeight.w500,
                ),
                shape: const StadiumBorder(side: BorderSide.none),
                side: BorderSide.none,
                onSelected: (_) => widget.onPriorityChanged(value),
              ),
            ),
          ),
          CompositedTransformTarget(
            link: _sortMenuLink,
            child: ActionChip(
              tooltip: 'Urutkan tugas',
              onPressed: _toggleSortMenu,
              backgroundColor:
                  isDark
                      ? scheme.primary.withValues(alpha: .22)
                      : scheme.primaryContainer,
              side: BorderSide.none,
              shape: const StadiumBorder(side: BorderSide.none),
              avatar: Icon(
                Icons.sort,
                size: 18,
                color: isDark ? scheme.primary : scheme.onPrimaryContainer,
              ),
              label: Text(switch (widget.sort) {
                TaskSort.deadline => 'Deadline',
                TaskSort.priority => 'Prioritas',
                TaskSort.title => 'Judul',
              },
              style: TextStyle(
                color: isDark ? scheme.primary : scheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              )),
            ),
          ),
        ],
      ),
    );
  }
}
