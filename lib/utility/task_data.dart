import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'task_model.dart';
import 'user_session.dart';

const _tasksStorageKey = 'mindplan.tasks.v1';

final List<Task> globalTasks = [];
bool _storageInitialized = false;

Future<void> initializeTaskStorage() async {
  final preferences = await SharedPreferences.getInstance();
  final rawTasks = preferences.getString(_tasksStorageKey);
  if (rawTasks == null || rawTasks.isEmpty) {
    _storageInitialized = true;
    return;
  }

  try {
    final decoded = jsonDecode(rawTasks);
    if (decoded is! List) return;

    final loadedTasks = <Task>[];
    for (final value in decoded) {
      if (value is Map) {
        try {
          final task = Task.fromJson(Map<String, dynamic>.from(value));
          if (task.isValid()) {
            loadedTasks.add(
              task.userId.isEmpty && UserSession.instance.isLoggedIn
                  ? task.copyWith(userId: UserSession.instance.userId)
                  : task,
            );
          }
        } on FormatException {
          continue;
        }
      }
    }
    globalTasks
      ..clear()
      ..addAll(loadedTasks);
    _storageInitialized = true;
  } on FormatException {
    _storageInitialized = true;
    return;
  }
}

String get _activeUserId => UserSession.instance.userId;
List<Task> get currentUserTasks =>
    globalTasks.where((task) => task.userId == _activeUserId).toList();

Future<void> refreshCurrentUserTasks() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_tasksStorageKey);
  if (raw == null) return;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return;
    final tasks = <Task>[];
    for (final item in decoded.whereType<Map>()) {
      try {
        final task = Task.fromJson(Map<String, dynamic>.from(item));
        if (task.isValid() && task.userId == _activeUserId) tasks.add(task);
      } on FormatException {
        continue;
      }
    }
    globalTasks.removeWhere((task) => task.userId == _activeUserId);
    globalTasks.addAll(tasks);
  } on FormatException {
    return;
  }
}

Future<void> migrateUnownedTasksToActiveUser() async {
  if (_activeUserId.isEmpty || globalTasks.any((task) => task.userId.isNotEmpty)) {
    return;
  }
  for (var index = 0; index < globalTasks.length; index++) {
    globalTasks[index] = globalTasks[index].copyWith(userId: _activeUserId);
  }
  await _saveTasks();
}

void _persistTasks() {
  unawaited(_saveTasks());
}

Future<void> _saveTasks() async {
  try {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _tasksStorageKey,
      jsonEncode(globalTasks.map((task) => task.toJson()).toList()),
    );
  } catch (_) {}
}

bool addTask(Task task) {
  final ownedTask = task.userId.isEmpty && _activeUserId.isNotEmpty
      ? task.copyWith(userId: _activeUserId)
      : task;
  if (!_storageInitialized ||
      _activeUserId.isEmpty ||
      !ownedTask.isValid() ||
      ownedTask.userId != _activeUserId ||
      globalTasks.any((item) => item.id == ownedTask.id)) {
    return false;
  }
  globalTasks.add(ownedTask);
  _persistTasks();
  return true;
}

List<Task> getAllTasks() => List.unmodifiable(currentUserTasks);

bool removeTask(String taskId) => deleteTask(taskId);

bool updateTask(String taskId, Task updatedTask) {
  final index = globalTasks.indexWhere(
    (task) => task.id == taskId && task.userId == _activeUserId,
  );
  if (taskId.isEmpty || index == -1 || !updatedTask.isValid()) return false;

  globalTasks[index] = updatedTask.userId == _activeUserId
      ? updatedTask
      : updatedTask.copyWith(userId: _activeUserId);
  _persistTasks();
  return true;
}

bool toggleTaskCompletion(String taskId) => toggleTaskStatus(taskId);

List<Task> getTasksByPriority(String priority) =>
    currentUserTasks
        .where((task) => task.priority == priority && task.isValid())
        .toList();

List<Task> getCompletedTasks() =>
    currentUserTasks.where((task) => task.isDone && task.isValid()).toList();

List<Task> getPendingTasks() =>
    currentUserTasks.where((task) => !task.isDone && task.isValid()).toList();

@Deprecated('Use getCompletedTasks instead.')
List<Task> getDoneTasks() => getCompletedTasks();

List<Task> getTodayTasks() {
  final now = DateTime.now();
  return currentUserTasks.where((task) {
    return task.isValid() &&
        task.deadline.year == now.year &&
        task.deadline.month == now.month &&
        task.deadline.day == now.day;
  }).toList();
}

bool deleteTask(String id) {
  if (id.isEmpty) return false;
  final index = globalTasks.indexWhere(
    (task) => task.id == id && task.userId == _activeUserId,
  );
  if (index == -1) return false;
  // Image attachments are embedded as Base64 in the task record, so removing
  // the record and persisting the task list also removes its image data.
  globalTasks.removeAt(index);
  _persistTasks();
  return true;
}

bool restoreTask(Task task, {int? index}) {
  final ownedTask = task.userId.isEmpty && _activeUserId.isNotEmpty
      ? task.copyWith(userId: _activeUserId)
      : task;
  if (!ownedTask.isValid() ||
      ownedTask.userId != _activeUserId ||
      globalTasks.any((item) => item.id == ownedTask.id)) {
    return false;
  }
  final safeIndex =
      index == null ? globalTasks.length : index.clamp(0, globalTasks.length);
  globalTasks.insert(safeIndex, ownedTask);
  _persistTasks();
  return true;
}

bool toggleTaskStatus(String id) {
  final index = globalTasks.indexWhere(
    (task) => task.id == id && task.userId == _activeUserId,
  );
  if (id.isEmpty || index == -1 || !globalTasks[index].isValid()) return false;

  final task = globalTasks[index];
  task.isDone = !task.isDone;
  task.completedAt = task.isDone ? DateTime.now() : null;
  _persistTasks();
  return true;
}

Task? getTaskById(String id) {
  if (id.isEmpty) return null;
  for (final task in globalTasks) {
    if (task.id == id && task.userId == _activeUserId && task.isValid()) {
      return task;
    }
  }
  return null;
}

Map<String, int> getTaskStatistics() {
  final tasks = currentUserTasks.where((task) => task.isValid()).toList();
  return {
    'total': tasks.length,
    'completed': tasks.where((task) => task.isDone).length,
    'pending': tasks.where((task) => !task.isDone).length,
    'today': getTodayTasks().length,
    'high_priority': tasks.where((task) => task.priority == 'Tinggi').length,
    'medium_priority': tasks.where((task) => task.priority == 'Sedang').length,
    'low_priority': tasks.where((task) => task.priority == 'Rendah').length,
  };
}

void cleanupInvalidTasks() {
  final originalCount = globalTasks.length;
  globalTasks.removeWhere((task) => !task.isValid());
  if (globalTasks.length != originalCount) _persistTasks();
}

List<Task> getTasksByDateRange(DateTime startDate, DateTime endDate) {
  if (startDate.isAfter(endDate)) return [];
  final start = DateTime(startDate.year, startDate.month, startDate.day);
  final end = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
  return currentUserTasks.where((task) {
    return task.isValid() &&
        !task.deadline.isBefore(start) &&
        !task.deadline.isAfter(end);
  }).toList();
}

List<Task> getUpcomingTasks({int days = 7}) {
  final start = DateTime.now();
  final end = start.add(Duration(days: days));
  return currentUserTasks.where((task) {
    return task.isValid() &&
        !task.isDone &&
        task.deadline.isAfter(start) &&
        task.deadline.isBefore(end);
  }).toList();
}

List<Task> getOverdueTasks() {
  final now = DateTime.now();
  return currentUserTasks.where((task) {
    return task.isValid() && !task.isDone && task.deadline.isBefore(now);
  }).toList();
}
