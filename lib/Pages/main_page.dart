import 'dart:async';

import 'package:flutter/material.dart';

import 'HomePage.dart';
import 'add_task_Page.dart';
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
    _Destination('Jadwal', Icons.calendar_month_outlined, Icons.calendar_month),
    _Destination('Statistik', Icons.bar_chart_outlined, Icons.bar_chart),
  ];

  final _homePageKey = GlobalKey();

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
      ),
      ScheduleWidget(),
      StatisticsPage(),
    ];

    return ThemedScaffoldBackground(
      child: LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 800;
        final extendedRail = constraints.maxWidth >= 1100;
        final content = IndexedStack(index: _selectedIndex, children: pages);

        if (useRail) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: Row(
              children: [
                NavigationRail(
                  extended: extendedRail,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected:
                      (index) => setState(() => _selectedIndex = index),
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerLow,
                  leading:
                      _selectedIndex == 2
                          ? null
                          : Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: FloatingActionButton.extended(
                              onPressed: _addTask,
                              elevation: 0,
                              highlightElevation: 0,
                              icon: const Icon(Icons.add),
                              label: Text(extendedRail ? 'Tambah tugas' : ''),
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              foregroundColor:
                                  Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                  labelType:
                      extendedRail
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                  destinations:
                      _destinations
                          .map(
                            (item) => NavigationRailDestination(
                              icon: Icon(item.icon),
                              selectedIcon: Icon(item.selectedIcon),
                              label: Text(item.label),
                            ),
                          )
                          .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: content,
          floatingActionButton:
              _selectedIndex == 2
                  ? null
                  : FloatingActionButton(
                    onPressed: _addTask,
                    tooltip: 'Tambah tugas',
                    elevation: 0,
                    highlightElevation: 0,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    child: const Icon(Icons.add),
                  ),
          bottomNavigationBar: Material(
            color: Colors.transparent,
            elevation: 0,
            child: SafeArea(
              top: false,
              child: ThemedFloatingSurface(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                padding: EdgeInsets.zero,
                borderRadius: 28,
                child: NavigationBarTheme(
              data: NavigationBarThemeData(
                height: 68,
                elevation: 0,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                indicatorColor:
                    Theme.of(context).brightness == Brightness.dark
                        ? Theme.of(context).colorScheme.primary.withValues(
                          alpha: .25,
                        )
                        : Theme.of(context).colorScheme.primaryContainer,
                iconTheme: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return IconThemeData(
                    color:
                        selected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                  );
                }),
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return TextStyle(
                    color:
                        selected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 11,
                  );
                }),
              ),
              child: NavigationBar(
                selectedIndex: _selectedIndex,
                onDestinationSelected:
                    (index) => setState(() => _selectedIndex = index),
                destinations:
                    _destinations
                        .map(
                          (item) => NavigationDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.selectedIcon),
                            label: item.label,
                          ),
                        )
                        .toList(),
              ),
              ),
            ),
          ),
          ),
        );
      },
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
