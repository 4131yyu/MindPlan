import 'dart:async';

import 'package:flutter/material.dart';

import '../utility/category_data.dart';
import '../utility/task_data.dart';
import '../utility/notification.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({super.key});

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  final _categoryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    categoryDataRevision.addListener(_handleCategoryDataChanged);
    unawaited(bindCurrentUserCategorySync());
  }

  void _handleCategoryDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    categoryDataRevision.removeListener(_handleCategoryDataChanged);
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    final added = await addTaskCategory(_categoryController.text);
    if (!mounted) return;
    if (added) {
      _categoryController.clear();
      setState(() {});
      NotificationHelper.showSuccess(
        context: context,
        message: 'Kategori berhasil ditambahkan.',
      );
    } else {
      NotificationHelper.showWarning(
        context: context,
        message: 'Gunakan nama kategori baru (maksimal 50 karakter).',
      );
    }
  }

  Future<void> _removeCategory(String category) async {
    final usage =
        currentUserTasks.where((task) => task.category == category).length;
    if (usage > 0) {
      NotificationHelper.showWarning(
        context: context,
        message: 'Kategori dipakai oleh $usage tugas dan tidak dapat dihapus.',
      );
      return;
    }
    final removed = await removeTaskCategory(category);
    if (removed && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Kategori Mata Kuliah'),
        centerTitle: false,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
              children: [
                Text(
                  'Atur kategorimu',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Buat daftar mata kuliah agar setiap tugas lebih rapi dan mudah dicari.',
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _categoryController,
                          maxLength: 50,
                          textCapitalization: TextCapitalization.words,
                          onSubmitted: (_) => _addCategory(),
                          decoration: const InputDecoration(
                            hintText: 'Contoh: Pemrograman Mobile',
                            prefixIcon: Icon(Icons.add_chart_outlined),
                            border: InputBorder.none,
                            counterText: '',
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: _addCategory,
                        child: const Text('Tambah'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  '${taskCategories.length} kategori tersedia',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                ...taskCategories.map(_categoryTile),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _categoryTile(String category) {
    final isDefault = defaultCategories.contains(category);
    final count =
        currentUserTasks.where((task) => task.category == category).length;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.school_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(
          category,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text('$count tugas'),
        trailing:
            isDefault
                ? Tooltip(
                  message: 'Kategori bawaan',
                  child: Icon(
                    Icons.lock_outline,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                )
                : IconButton(
                  tooltip: 'Hapus kategori',
                  onPressed: () => _removeCategory(category),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: const Color(0xFFB96C72),
                  ),
                ),
      ),
    );
  }
}
