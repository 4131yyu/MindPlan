import 'dart:async';

import 'package:flutter/material.dart';

import 'HomePage.dart';
import 'add_task_Page.dart';
import 'tasks_page.dart';
import 'schedule_page.dart';
import 'statistics_page.dart';
import '../utility/task_data.dart';
import '../utility/themed_surface.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    taskDataRevision.addListener(_handleTaskDataChanged);
    unawaited(bindCurrentUserTaskSync());
  }

  void _handleTaskDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    taskDataRevision.removeListener(_handleTaskDataChanged);
    super.dispose();
  }

  final _destinations = const [
    _Destination('Beranda', Icons.home_outlined, Icons.home),
    _Destination('Tugas', Icons.checklist_outlined, Icons.checklist_rounded),
    _Destination('Jadwal', Icons.calendar_month_outlined, Icons.calendar_month),
    _Destination('Statistik', Icons.bar_chart_outlined, Icons.bar_chart),
  ];

  final _homePageKey = GlobalKey();
  final _navigationTourKey = GlobalKey();
  final _addTaskTourKey = GlobalKey();

  Future<void> _addTask() async {
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const AddTaskPage()));
    if (created == true && mounted) {
      await refreshCurrentUserTasks();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        key: _homePageKey,
        onNavigate: (index) => setState(() => _selectedIndex = index),
        navigationTourKey: _navigationTourKey,
        addTaskTourKey: _addTaskTourKey,
      ),
      TasksPage(isActive: _selectedIndex == 1),
      ScheduleWidget(isActive: _selectedIndex == 2),
      StatisticsPage(isActive: _selectedIndex == 3),
    ];

    final scheme = Theme.of(context).colorScheme;
    return ThemedScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: IndexedStack(index: _selectedIndex, children: pages),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    key: _navigationTourKey,
                    padding: EdgeInsets.zero,
                    child: ThemedFloatingSurface(
                      margin: EdgeInsets.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      borderRadius: 32,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final tabWidth = constraints.maxWidth / 4;
                          return SizedBox(
                            width: constraints.maxWidth,
                            height: 52,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                AnimatedPositioned(
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOutCubic,
                                  left: _selectedIndex * tabWidth,
                                  top: 0,
                                  bottom: 0,
                                  width: tabWidth,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 4,
                                    ),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: scheme.primary,
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    for (
                                      var index = 0;
                                      index < _destinations.length;
                                      index++
                                    )
                                      Expanded(
                                        child: _NavigationPillItem(
                                          destination: _destinations[index],
                                          selected: _selectedIndex == index,
                                          onPressed:
                                              () => setState(
                                                () => _selectedIndex = index,
                                              ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  key: _addTaskTourKey,
                  width: 54,
                  height: 54,
                  child: Material(
                    color: scheme.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _addTask,
                      child: Icon(
                        Icons.add_rounded,
                        color: scheme.onPrimary,
                        size: 29,
                      ),
                    ),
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

class _Destination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _Destination(this.label, this.icon, this.selectedIcon);
}

class _NavigationPillItem extends StatelessWidget {
  const _NavigationPillItem({
    required this.destination,
    required this.selected,
    required this.onPressed,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: Tooltip(
        message: destination.label,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onPressed,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 34,
                height: 28,
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(
                    end: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                  ),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  builder:
                      (context, color, _) => AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder:
                            (child, animation) => FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: Tween<double>(
                                  begin: .92,
                                  end: 1,
                                ).animate(animation),
                                child: child,
                              ),
                            ),
                        child: Icon(
                          selected
                              ? destination.selectedIcon
                              : destination.icon,
                          key: ValueKey(selected),
                          size: 19,
                          color: color,
                        ),
                      ),
                ),
              ),
              const SizedBox(height: 0),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 9.5,
                  height: 1.05,
                  color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 11,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(destination.label, maxLines: 1),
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
