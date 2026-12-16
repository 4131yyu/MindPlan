import 'dart:async';

import 'package:flutter/material.dart';

import '../utility/category_data.dart';
import '../utility/task_data.dart';
import '../utility/notification.dart';
import '../utility/themed_surface.dart';
import '../utility/page_header.dart';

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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final scheme = theme.colorScheme;
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: ThemedCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: scheme.error.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.category_outlined, color: scheme.error),
                ),
                const SizedBox(height: 16),
                Text(
                  'Hapus kategori?',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Kategori "$category" akan dihapus.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.error,
                        foregroundColor: scheme.onError,
                      ),
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (confirmed != true || !mounted) return;
    final removed = await removeTaskCategory(category);
    if (removed && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ThemedScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const MindPlanPageHeader(title: 'Kategori Mata Kuliah'),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 110),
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
                  ThemedCard(
                    padding: const EdgeInsets.all(14),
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
      ),
    );
  }

  Widget _categoryTile(String category) {
    final isDefault = defaultCategories.contains(category);
    final count =
        currentUserTasks.where((task) => task.category == category).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ThemedCard(
        padding: EdgeInsets.zero,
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
                    icon: Icon(
                      Icons.delete_outline,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
        ),
      ),
    );
  }
}
