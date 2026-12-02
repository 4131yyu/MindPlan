import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'user_session.dart';

const _categoriesStorageKey = 'mindplan.categories.v1';
const defaultCategories = ['Kerja', 'Pribadi', 'Belajar', 'Proyek', 'Lainnya'];

final List<String> taskCategories = [...defaultCategories];
final ValueNotifier<int> categoryDataRevision = ValueNotifier<int>(0);
StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _categorySubscription;
String _boundCategoryUserId = '';

Future<void> initializeCategoryStorage() async {
  final preferences = await SharedPreferences.getInstance();
  final savedCategories = preferences.getStringList(_categoriesStorageKey);
  if (savedCategories == null) return;

  final cleanedCategories =
      savedCategories
          .map((category) => category.trim())
          .where((category) => category.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
  taskCategories
    ..clear()
    ..addAll({...defaultCategories, ...cleanedCategories});
  _notifyCategoryDataChanged();
}

Future<void> bindCurrentUserCategorySync() async {
  String uid;
  try {
    uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  } catch (_) {
    return;
  }
  if (uid.isEmpty || uid != UserSession.instance.userId) {
    await _categorySubscription?.cancel();
    _categorySubscription = null;
    _boundCategoryUserId = '';
    taskCategories
      ..clear()
      ..addAll(defaultCategories);
    _notifyCategoryDataChanged();
    return;
  }
  if (_boundCategoryUserId == uid && _categorySubscription != null) return;

  final localCustom =
      taskCategories
          .where((category) => !defaultCategories.contains(category))
          .toList();
  await _categorySubscription?.cancel();
  _boundCategoryUserId = uid;
  final collection = FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('categories');
  var firstSnapshot = true;
  _categorySubscription = collection.snapshots().listen(
    (snapshot) {
      if (FirebaseAuth.instance.currentUser?.uid != uid ||
          UserSession.instance.userId != uid) {
        return;
      }
      final cloudCustom =
          snapshot.docs
              .map((doc) => doc.data()['name']?.toString().trim() ?? '')
              .where((name) => name.isNotEmpty)
              .toSet();
      final isFirstEmptySnapshot = firstSnapshot && snapshot.docs.isEmpty;
      if (isFirstEmptySnapshot && localCustom.isNotEmpty) {
        for (final category in localCustom) {
          unawaited(_writeCategoryToCloud(uid, category));
        }
      }
      firstSnapshot = false;
      if (!isFirstEmptySnapshot) {
        taskCategories
          ..clear()
          ..addAll(defaultCategories)
          ..addAll(cloudCustom.toList()..sort());
        unawaited(_persistCategories());
        _notifyCategoryDataChanged();
      }
    },
    onError: (Object error) {
      debugPrint('Sinkronisasi kategori Firestore gagal: $error');
    },
  );
}

Future<void> clearCategoryCacheForUser(
  String uid, {
  bool removePersisted = false,
}) async {
  if (uid.isEmpty) return;
  if (_boundCategoryUserId == uid) {
    await _categorySubscription?.cancel();
    _categorySubscription = null;
    _boundCategoryUserId = '';
  }
  taskCategories
    ..clear()
    ..addAll(defaultCategories);
  _notifyCategoryDataChanged();
  if (removePersisted) {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_categoriesStorageKey, defaultCategories);
  }
}

Future<bool> addTaskCategory(String value) async {
  final category = value.trim();
  if (category.isEmpty || category.length > 50) return false;
  if (taskCategories.any(
    (item) => item.toLowerCase() == category.toLowerCase(),
  )) {
    return false;
  }
  taskCategories.add(category);
  taskCategories.sort();
  await _persistCategories();
  final uid = _activeUserId;
  if (uid.isNotEmpty) unawaited(_writeCategoryToCloud(uid, category));
  _notifyCategoryDataChanged();
  return true;
}

Future<bool> removeTaskCategory(String category) async {
  if (defaultCategories.contains(category) ||
      !taskCategories.remove(category)) {
    return false;
  }
  await _persistCategories();
  final uid = _activeUserId;
  if (uid.isNotEmpty) unawaited(_deleteCategoryFromCloud(uid, category));
  _notifyCategoryDataChanged();
  return true;
}

Future<void> _persistCategories() async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setStringList(_categoriesStorageKey, taskCategories);
}

String get _activeUserId {
  try {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return uid == UserSession.instance.userId ? uid : '';
  } catch (_) {
    return '';
  }
}

String _categoryDocumentId(String category) => base64Url
    .encode(utf8.encode(category.trim().toLowerCase()))
    .replaceAll('=', '');

Future<void> _writeCategoryToCloud(String uid, String category) async {
  if (uid != _activeUserId) return;
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        .doc(_categoryDocumentId(category))
        .set({
          'name': category.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
  } catch (error) {
    debugPrint('Gagal menyinkronkan kategori $category: $error');
  }
}

Future<void> _deleteCategoryFromCloud(String uid, String category) async {
  if (uid != _activeUserId) return;
  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        .doc(_categoryDocumentId(category))
        .delete();
  } catch (error) {
    debugPrint('Gagal menghapus kategori $category dari Firestore: $error');
  }
}

void _notifyCategoryDataChanged() {
  categoryDataRevision.value++;
}
