import 'package:shared_preferences/shared_preferences.dart';

const _categoriesStorageKey = 'mindplan.categories.v1';
const defaultCategories = ['Kerja', 'Pribadi', 'Belajar', 'Proyek', 'Lainnya'];

final List<String> taskCategories = [...defaultCategories];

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
  return true;
}

Future<bool> removeTaskCategory(String category) async {
  if (defaultCategories.contains(category) ||
      !taskCategories.remove(category)) {
    return false;
  }
  await _persistCategories();
  return true;
}

Future<void> _persistCategories() async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setStringList(_categoriesStorageKey, taskCategories);
}
