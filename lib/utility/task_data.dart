import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'task_model.dart';
import 'user_session.dart';
import 'reminder_service.dart';

const _tasksStorageKey = 'mindplan.tasks.v1';
const maxTaskImageBase64Bytes = 700 * 1024;
const maxTaskImageCount = 5;

final List<Task> globalTasks = [];
final ValueNotifier<int> taskDataRevision = ValueNotifier<int>(0);
bool _storageInitialized = false;
String _boundCloudUserId = '';
StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _taskCloudSubscription;
Future<void> _pendingTaskPreferenceWrite = Future<void>.value();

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
  } finally {
    _storageInitialized = true;
  }
}

String get _activeUserId {
  try {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return uid == UserSession.instance.userId ? uid : '';
  } catch (_) {
    return '';
  }
}

List<Task> get currentUserTasks {
  final uid = _activeUserId;
  if (uid.isEmpty) return const [];
  return globalTasks.where((task) => task.userId == uid).toList();
}

Future<void> refreshCurrentUserTasks() async {
  final uid = _activeUserId;
  if (uid.isEmpty || uid != UserSession.instance.userId) return;
  try {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks')
        .get(const GetOptions(source: Source.server));
    _replaceTasksForUser(uid, snapshot.docs.map(_taskFromDocument));
    _persistTasks();
  } catch (error) {
    debugPrint('Gagal memuat tugas Firestore, memakai cache lokal: $error');
    await _loadLocalTasksForUser(uid);
  }
}

/// Connects the active Firebase user to their task collection and listens for
/// changes from other devices. Call after restoring/logging in the session.
Future<void> bindCurrentUserTaskSync() async {
  final firebaseUid = _activeUserId;
  if (firebaseUid.isEmpty || firebaseUid != UserSession.instance.userId) {
    await stopTaskCloudSync();
    if (globalTasks.isNotEmpty) {
      globalTasks.clear();
      _notifyTaskDataChanged();
    }
    return;
  }
  if (_boundCloudUserId == firebaseUid && _taskCloudSubscription != null) {
    return;
  }

  final oldUid = _boundCloudUserId;
  await _taskCloudSubscription?.cancel();
  _taskCloudSubscription = null;
  _boundCloudUserId = firebaseUid;
  await _loadLocalTasksForUser(firebaseUid);

  // Import legacy local tasks owned by this user's former username key.
  final legacyOwner = UserSession.instance.currentUsername;
  for (var index = 0; index < globalTasks.length; index++) {
    final task = globalTasks[index];
    if (task.userId.isEmpty || task.userId == legacyOwner) {
      globalTasks[index] = task.copyWith(userId: firebaseUid);
      _syncTaskInBackground(globalTasks[index]);
    }
  }
  if (oldUid != firebaseUid) {
    globalTasks.removeWhere((task) => task.userId != firebaseUid);
  }

  final collection = FirebaseFirestore.instance
      .collection('users')
      .doc(firebaseUid)
      .collection('tasks');
  _taskCloudSubscription = collection.snapshots().listen(
    (snapshot) {
      if (_activeUserId != firebaseUid ||
          UserSession.instance.userId != firebaseUid) {
        return;
      }
      _replaceTasksForUser(firebaseUid, snapshot.docs.map(_taskFromDocument));
      _persistTasks();
    },
    onError: (Object error) {
      debugPrint('Sinkronisasi real-time tugas gagal: $error');
    },
  );
  _persistTasks();
  unawaited(refreshCurrentUserTasks());
}

Future<void> stopTaskCloudSync() async {
  await _taskCloudSubscription?.cancel();
  _taskCloudSubscription = null;
  _boundCloudUserId = '';
}

Future<void> clearTaskCacheForUser(
  String uid, {
  bool removePersisted = false,
}) async {
  if (uid.isEmpty) return;
  if (_boundCloudUserId == uid) await stopTaskCloudSync();
  globalTasks.removeWhere((task) => task.userId == uid);
  _notifyTaskDataChanged();
  if (!removePersisted) return;
  await _pendingTaskPreferenceWrite;
  final preferences = await SharedPreferences.getInstance();
  final raw = preferences.getString(_tasksStorageKey);
  if (raw == null) return;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return;
    final retained =
        decoded.where((value) {
          return value is Map && value['userId']?.toString() != uid;
        }).toList();
    await preferences.setString(_tasksStorageKey, jsonEncode(retained));
  } on FormatException {
    await preferences.remove(_tasksStorageKey);
  }
}

Task _taskFromDocument(QueryDocumentSnapshot<Map<String, dynamic>> document) {
  return Task.fromJson({
    ...document.data(),
    'id': document.id,
    'userId': _boundCloudUserId,
  });
}

void _replaceTasksForUser(String uid, Iterable<Task> newTasks) {
  final valid =
      newTasks.where((task) => task.isValid() && task.userId == uid).toList();
  globalTasks.removeWhere((task) => task.userId == uid);
  globalTasks.addAll(valid);
  _notifyTaskDataChanged();
}

Future<void> _loadLocalTasksForUser(String uid) async {
  final preferences = await SharedPreferences.getInstance();
  final raw = preferences.getString(_tasksStorageKey);
  if (raw == null) return;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return;
    final tasks = <Task>[];
    for (final item in decoded.whereType<Map>()) {
      try {
        final task = Task.fromJson(Map<String, dynamic>.from(item));
        if (task.isValid() && task.userId == uid) tasks.add(task);
      } on FormatException {
        continue;
      }
    }
    _replaceTasksForUser(uid, tasks);
  } on FormatException {
    return;
  }
}

Future<bool> syncTaskToCloud(Task task) => _writeTaskToCloud(task);

Future<bool> _writeTaskToCloud(Task task) async {
  final uid = task.userId;
  if (uid.isEmpty ||
      uid != _activeUserId ||
      uid != UserSession.instance.userId) {
    return false;
  }
  if (!isTaskImagePayloadWithinFirestoreLimit(task)) {
    debugPrint('Lampiran tugas ${task.id} melebihi batas payload Firestore.');
    return false;
  }
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks')
        .doc(task.id)
        .set(task.toJson());
    return true;
  } catch (error) {
    debugPrint('Gagal menyinkronkan tugas ${task.id}: $error');
    return false;
  }
}

void _syncTaskInBackground(Task task) {
  unawaited(_writeTaskToCloud(task).then<void>((_) {}));
}

int taskImageBase64PayloadBytes(Iterable<String> images) =>
    images.fold<int>(0, (total, image) => total + image.length);

bool isTaskImagePayloadWithinFirestoreLimit(Task task) {
  var size = taskImageBase64PayloadBytes(task.imageBase64List);
  var count = task.imageBase64List.length;
  final legacyImage = task.imageBase64;
  if (legacyImage != null && !task.imageBase64List.contains(legacyImage)) {
    size += legacyImage.length;
    count++;
  }
  return count <= maxTaskImageCount && size <= maxTaskImageBase64Bytes;
}

Future<void> _deleteTaskFromCloud(String uid, String taskId) async {
  if (uid.isEmpty || uid != _activeUserId) return;
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('tasks')
        .doc(taskId)
        .delete();
  } catch (error) {
    debugPrint('Gagal menghapus tugas $taskId dari Firestore: $error');
  }
}

void _notifyTaskDataChanged() {
  taskDataRevision.value++;
  unawaited(ReminderService.instance.rescheduleTasks(currentUserTasks));
}

Future<void> migrateUnownedTasksToActiveUser() async {
  if (_activeUserId.isEmpty) return;
  for (var index = 0; index < globalTasks.length; index++) {
    if (globalTasks[index].userId.isEmpty) {
      globalTasks[index] = globalTasks[index].copyWith(userId: _activeUserId);
      _syncTaskInBackground(globalTasks[index]);
    }
  }
  await _saveTasks();
}

void _persistTasks() {
  unawaited(_saveTasks());
}

Future<void> _saveTasks() async {
  try {
    final serialized = jsonEncode(
      globalTasks.map((task) => task.toJson()).toList(),
    );
    final write = _pendingTaskPreferenceWrite.then((_) async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_tasksStorageKey, serialized);
    });
    _pendingTaskPreferenceWrite = write.catchError((Object _) {});
    await write;
  } catch (_) {}
}

void _persistTaskChange(Task task) {
  _persistTasks();
  _syncTaskInBackground(task);
  _notifyTaskDataChanged();
}

bool addTask(Task task) {
  final ownedTask =
      task.userId.isEmpty && _activeUserId.isNotEmpty
          ? task.copyWith(userId: _activeUserId)
          : task;
  if (!_storageInitialized ||
      _activeUserId.isEmpty ||
      !ownedTask.isValid() ||
      !isTaskImagePayloadWithinFirestoreLimit(ownedTask) ||
      ownedTask.userId != _activeUserId ||
      globalTasks.any((item) => item.id == ownedTask.id)) {
    return false;
  }
  globalTasks.add(ownedTask);
  _persistTaskChange(ownedTask);
  return true;
}

List<Task> getAllTasks() => List.unmodifiable(currentUserTasks);

bool removeTask(String taskId) => deleteTask(taskId);

bool updateTask(String taskId, Task updatedTask) {
  if (_activeUserId.isEmpty) return false;
  final index = globalTasks.indexWhere(
    (task) => task.id == taskId && task.userId == _activeUserId,
  );
  if (taskId.isEmpty ||
      index == -1 ||
      !updatedTask.isValid() ||
      !isTaskImagePayloadWithinFirestoreLimit(updatedTask)) {
    return false;
  }

  globalTasks[index] =
      updatedTask.userId == _activeUserId
          ? updatedTask
          : updatedTask.copyWith(userId: _activeUserId);
  _persistTaskChange(globalTasks[index]);
  return true;
}

bool updateTaskSubtasks(String taskId, List<Subtask> subtasks) {
  final task = getTaskById(taskId);
  if (task == null) return false;
  return updateTask(taskId, task.copyWith(subtasks: subtasks));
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
  if (id.isEmpty || _activeUserId.isEmpty) return false;
  final index = globalTasks.indexWhere(
    (task) => task.id == id && task.userId == _activeUserId,
  );
  if (index == -1) return false;
  // Image attachments are embedded as Base64 in the task record, so removing
  // the record and persisting the task list also removes its image data.
  final uid = globalTasks[index].userId;
  unawaited(ReminderService.instance.cancelTaskReminder(id));
  globalTasks.removeAt(index);
  _persistTasks();
  _notifyTaskDataChanged();
  unawaited(_deleteTaskFromCloud(uid, id));
  return true;
}

bool restoreTask(Task task, {int? index}) {
  if (_activeUserId.isEmpty) return false;
  final ownedTask =
      task.userId.isEmpty && _activeUserId.isNotEmpty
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
  _persistTaskChange(ownedTask);
  return true;
}

bool toggleTaskStatus(String id) {
  if (_activeUserId.isEmpty) return false;
  final index = globalTasks.indexWhere(
    (task) => task.id == id && task.userId == _activeUserId,
  );
  if (id.isEmpty || index == -1 || !globalTasks[index].isValid()) return false;

  final task = globalTasks[index];
  task.isDone = !task.isDone;
  task.completedAt = task.isDone ? DateTime.now() : null;
  _persistTaskChange(task);
  return true;
}

Task? getTaskById(String id) {
  if (id.isEmpty || _activeUserId.isEmpty) return null;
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
