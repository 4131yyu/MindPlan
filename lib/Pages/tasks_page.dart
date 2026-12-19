import 'dart:async';

import 'package:flutter/material.dart';

import '../utility/task_card.dart';
import '../utility/task_data.dart';
import '../utility/task_model.dart';
import '../utility/themed_surface.dart';
import '../utility/app_tour_service.dart';
import 'Task_detail_Page.dart';

enum _TaskStatusFilter { all, active, completed, today, overdue }

enum _TaskSort { newest, oldest, deadline, priority, title }

class TasksPage extends StatefulWidget {
  const TasksPage({super.key, this.isActive = true});

  final bool isActive;

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _searchTourKey = GlobalKey();
  final GlobalKey _filterTourKey = GlobalKey();
  final GlobalKey _taskListTourKey = GlobalKey();
  _TaskStatusFilter _status = _TaskStatusFilter.all;
  _TaskSort _sort = _TaskSort.newest;
  String _priority = 'Semua';
  bool _tourStartRequested = false;
  bool _cardGestureTourRequested = false;

  @override
  void initState() {
    super.initState();
    taskDataRevision.addListener(_refresh);
    AppTourService.activityRevision.addListener(_handleTourActivityChanged);
    if (widget.isActive) _scheduleTourStart();
  }

  @override
  void didUpdateWidget(covariant TasksPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _scheduleTourStart();
      _scheduleCardGestureTour();
    }
  }

  void _scheduleTourStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeStartTour();
    });
  }

  void _maybeStartTour() {
    if (!widget.isActive ||
        AppTourService.isShowing ||
        _tourStartRequested ||
        _searchTourKey.currentContext == null ||
        _filterTourKey.currentContext == null ||
        _taskListTourKey.currentContext == null) {
      return;
    }
    _tourStartRequested = true;
    unawaited(
      AppTourService.startIfNeeded(
        context: context,
        page: AppTourService.tasks,
        steps: [
          AppTourStep(
            id: 'tasks_search',
            key: _searchTourKey,
            title: 'Cari Tugas',
            description:
                'Temukan tugas berdasarkan judul, deskripsi, atau kategori.',
          ),
          AppTourStep(
            id: 'tasks_filters',
            key: _filterTourKey,
            title: 'Filter dan Urutkan',
            description:
                'Saring tugas menurut status dan pilih urutan yang kamu perlukan.',
          ),
          AppTourStep(
            id: 'tasks_list',
            key: _taskListTourKey,
            title: 'Daftar Tugas',
            description:
                'Ketuk kartu untuk melihat detail, atau gunakan kontrolnya untuk mengelola tugas.',
          ),
        ],
      ),
    );
    _scheduleCardGestureTour();
  }

  void _handleTourActivityChanged() {
    if (!mounted || AppTourService.isShowing) return;
    _scheduleTourStart();
    _scheduleCardGestureTour();
  }

  void _scheduleCardGestureTour() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeStartCardGestureTour();
    });
  }

  void _maybeStartCardGestureTour() {
    if (!widget.isActive ||
        AppTourService.isShowing ||
        _cardGestureTourRequested ||
        _filteredTasks().isEmpty ||
        _taskListTourKey.currentContext == null) {
      return;
    }
    _cardGestureTourRequested = true;
    unawaited(
      AppTourService.startIfNeeded(
        context: context,
        page: AppTourService.taskCardGesture,
        steps: [
          AppTourStep(
            id: 'task_card_gesture',
            key: _taskListTourKey,
            title: 'Interaksi Kartu Tugas',
            description:
                'Geser kartu ke kanan untuk menandai selesai atau ke kiri untuk menghapus. Ketuk kartu untuk membuka detail dan lampiran; tombol status di kanan juga menandai tugas selesai.',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    taskDataRevision.removeListener(_refresh);
    AppTourService.activityRevision.removeListener(_handleTourActivityChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {});
    _scheduleCardGestureTour();
  }

  List<Task> _filteredTasks() {
    final query = _searchController.text.trim().toLowerCase();
    final result =
        currentUserTasks.where((task) {
          if (!task.isValid()) return false;
          final statusMatches = switch (_status) {
            _TaskStatusFilter.all => true,
            _TaskStatusFilter.active => !task.isDone,
            _TaskStatusFilter.completed => task.isDone,
            _TaskStatusFilter.today => task.isToday(),
            _TaskStatusFilter.overdue => task.isOverdue(),
          };
          final priorityMatches =
              _priority == 'Semua' || task.priority == _priority;
          final text =
              '${task.title} ${task.description} ${task.category} ${task.courseName}'
                  .toLowerCase();
          return statusMatches && priorityMatches && text.contains(query);
        }).toList();

    result.sort(
      (a, b) => switch (_sort) {
        _TaskSort.newest => b.createdAt.compareTo(a.createdAt),
        _TaskSort.oldest => a.createdAt.compareTo(b.createdAt),
        _TaskSort.deadline => a.deadline.compareTo(b.deadline),
        _TaskSort.priority => b.getPriorityLevel().compareTo(
          a.getPriorityLevel(),
        ),
        _TaskSort.title => a.title.toLowerCase().compareTo(
          b.title.toLowerCase(),
        ),
      },
    );
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final tasks = _filteredTasks();
    final validTasks =
        currentUserTasks.where((task) => task.isValid()).toList();
    final activeCount = validTasks.where((task) => !task.isDone).length;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 72,
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Semua Tugas',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$activeCount aktif dari ${validTasks.length} tugas',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      body: Column(
        children: [
          Padding(
            key: _searchTourKey,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: ThemedFloatingSurface(
              borderRadius: 14,
              padding: EdgeInsets.zero,
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  filled: false,
                  hintText: 'Cari judul, deskripsi, atau kategori',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon:
                      _searchController.text.isEmpty
                          ? null
                          : IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            key: _filterTourKey,
            padding: EdgeInsets.zero,
            child: _UnifiedFilterSortBar(
              status: _status,
              priority: _priority,
              sort: _sort,
              taskCount: tasks.length,
              onStatusChanged: (value) => setState(() => _status = value),
              onPriorityChanged: (value) => setState(() => _priority = value),
              onSortChanged: (value) => setState(() => _sort = value),
            ),
          ),
          Expanded(
            child:
                tasks.isEmpty
                    ? Center(
                      key: _taskListTourKey,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.assignment_outlined,
                              size: 42,
                              color: scheme.primary.withValues(alpha: .75),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Tugas tidak ditemukan',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ubah pencarian atau filter status.',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    )
                    : RefreshIndicator(
                      onRefresh: refreshCurrentUserTasks,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 144),
                        itemCount: tasks.length,
                        itemBuilder: (context, index) {
                          final task = tasks[index];
                          return TaskCard(
                            key: index == 0 ? _taskListTourKey : null,
                            task: task,
                            onTap:
                                () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => TaskDetailPage(task: task),
                                  ),
                                ),
                            onToggle: (_) => toggleTaskStatus(task.id),
                            onSwipeRight: () => toggleTaskStatus(task.id),
                            onSwipeLeft: () => _confirmDelete(task),
                            onDelete: () => _confirmDelete(task),
                          );
                        },
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Hapus tugas?'),
            content: Text('Tugas “${task.title}” akan dihapus.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
    );
    if (confirmed == true) deleteTask(task.id);
  }
}

enum _FilterMenuType { priority, sort }

class _UnifiedFilterSortBar extends StatefulWidget {
  const _UnifiedFilterSortBar({
    required this.status,
    required this.priority,
    required this.sort,
    required this.taskCount,
    required this.onStatusChanged,
    required this.onPriorityChanged,
    required this.onSortChanged,
  });

  final _TaskStatusFilter status;
  final String priority;
  final _TaskSort sort;
  final int taskCount;
  final ValueChanged<_TaskStatusFilter> onStatusChanged;
  final ValueChanged<String> onPriorityChanged;
  final ValueChanged<_TaskSort> onSortChanged;

  @override
  State<_UnifiedFilterSortBar> createState() => _UnifiedFilterSortBarState();
}

class _UnifiedFilterSortBarState extends State<_UnifiedFilterSortBar>
    with SingleTickerProviderStateMixin {
  static const _priorities = ['Semua', 'Tinggi', 'Sedang', 'Rendah'];

  final LayerLink _priorityMenuLink = LayerLink();
  final LayerLink _sortMenuLink = LayerLink();
  late final AnimationController _menuController;
  OverlayEntry? _menuEntry;
  _FilterMenuType? _openMenu;

  @override
  void initState() {
    super.initState();
    _menuController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 180),
    );
  }

  @override
  void dispose() {
    _menuEntry?.remove();
    _menuController.dispose();
    super.dispose();
  }

  String _sortLabel(_TaskSort value) => switch (value) {
    _TaskSort.newest => 'Terbaru',
    _TaskSort.oldest => 'Terlama',
    _TaskSort.deadline => 'Deadline',
    _TaskSort.priority => 'Prioritas',
    _TaskSort.title => 'Judul',
  };

  Widget _buildStatusTabs(BuildContext context) {
    const values = [
      _TaskStatusFilter.all,
      _TaskStatusFilter.active,
      _TaskStatusFilter.completed,
    ];
    const labels = ['Semua', 'Belum selesai', 'Selesai'];
    final selectedIndex = values.indexOf(widget.status);
    final labelStyle =
        Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ) ??
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w500);
    final scheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final tabWidth = constraints.maxWidth / values.length;
        return SizedBox(
          height: 46,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                left: selectedIndex * tabWidth,
                top: 5,
                bottom: 5,
                width: tabWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: scheme.primary.withValues(
                        alpha:
                            Theme.of(context).brightness == Brightness.dark
                                ? .22
                                : .14,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var index = 0; index < values.length; index++)
                    Expanded(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          splashColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          overlayColor: const WidgetStatePropertyAll(
                            Colors.transparent,
                          ),
                          splashFactory: NoSplash.splashFactory,
                          onTap: () => widget.onStatusChanged(values[index]),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: AnimatedDefaultTextStyle(
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutCubic,
                                  style: labelStyle.copyWith(
                                    color:
                                        widget.status == values[index]
                                            ? scheme.primary
                                            : scheme.onSurfaceVariant,
                                    fontWeight:
                                        widget.status == values[index]
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                  ),
                                  child: Text(labels[index], maxLines: 1),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _toggleMenu(_FilterMenuType menu) {
    if (_menuEntry != null) {
      _closeMenu();
      return;
    }
    _openMenu = menu;
    final overlay = Overlay.of(context);
    _menuEntry = OverlayEntry(builder: _buildMenuOverlay);
    overlay.insert(_menuEntry!);
    _menuController.forward(from: 0);
  }

  Widget _buildMenuOverlay(BuildContext overlayContext) {
    final menu = _openMenu;
    if (menu == null) return const SizedBox.shrink();
    final link =
        menu == _FilterMenuType.priority ? _priorityMenuLink : _sortMenuLink;
    final items =
        menu == _FilterMenuType.priority
            ? _priorities.length
            : _TaskSort.values.length;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _closeMenu,
            child: const SizedBox.expand(),
          ),
        ),
        CompositedTransformFollower(
          link: link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomRight,
          followerAnchor: Alignment.topRight,
          offset: const Offset(0, 8),
          child: AnimatedBuilder(
            animation: _menuController,
            builder:
                (context, child) => Opacity(
                  opacity: _menuController.value,
                  child: Transform.translate(
                    offset: Offset(0, -7 * (1 - _menuController.value)),
                    child: Transform.scale(
                      scale: .98 + .02 * _menuController.value,
                      alignment: Alignment.topRight,
                      child: child,
                    ),
                  ),
                ),
            child: Material(
              color: Colors.transparent,
              child: ThemedCard(
                borderRadius: 14,
                padding: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  width: menu == _FilterMenuType.priority ? 168 : 208,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = 0; index < items; index++)
                        _buildMenuItem(menu, index, overlayContext),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(
    _FilterMenuType menu,
    int index,
    BuildContext overlayContext,
  ) {
    final scheme = Theme.of(overlayContext).colorScheme;
    final isPriority = menu == _FilterMenuType.priority;
    final priority = isPriority ? _priorities[index] : null;
    final sort = isPriority ? null : _TaskSort.values[index];
    final label = priority ?? _sortLabel(sort!);
    final selected =
        isPriority ? widget.priority == priority : widget.sort == sort;
    final animation = CurvedAnimation(
      parent: _menuController,
      curve: Interval(index * .08, 1, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -.06),
          end: Offset.zero,
        ).animate(animation),
        child: InkWell(
          onTap: () async {
            await _closeMenu();
            if (!mounted) return;
            if (isPriority) {
              widget.onPriorityChanged(priority!);
            } else {
              widget.onSortChanged(sort!);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                if (selected)
                  Icon(Icons.check_rounded, color: scheme.primary, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _closeMenu() async {
    final entry = _menuEntry;
    if (entry == null) return;
    try {
      await _menuController.reverse();
    } catch (_) {
      return;
    }
    entry.remove();
    if (identical(_menuEntry, entry)) {
      _menuEntry = null;
      _openMenu = null;
    }
  }

  Widget _dropdownButton({
    required LayerLink link,
    required IconData icon,
    required String label,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isSortMenu = identical(link, _sortMenuLink);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isSortMenu ? 116 : 92),
      child: Tooltip(
        message: tooltip,
        child: CompositedTransformTarget(
          link: link,
          child: ThemedFloatingSurface(
            padding: EdgeInsets.zero,
            borderRadius: 20,
            borderRadiusGeometry: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 14, color: scheme.primary),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 14,
                      color: scheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ThemedFloatingSurface(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            borderRadius: 24,
            child: SizedBox(height: 46, child: _buildStatusTabs(context)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${widget.taskCount} tugas',
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _dropdownButton(
                      link: _priorityMenuLink,
                      icon: Icons.flag_outlined,
                      label: widget.priority,
                      tooltip: 'Filter prioritas',
                      onPressed: () => _toggleMenu(_FilterMenuType.priority),
                    ),
                    const SizedBox(width: 8),
                    _dropdownButton(
                      link: _sortMenuLink,
                      icon: Icons.sort_rounded,
                      label: _sortLabel(widget.sort),
                      tooltip: 'Urutkan tugas',
                      onPressed: () => _toggleMenu(_FilterMenuType.sort),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
