import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project_application_uas/utility/notification.dart';
import '../utility/task_attachment_picker.dart';
import '../utility/task_model.dart';
import '../utility/task_data.dart';
import '../utility/reminder_service.dart';
import 'edit_task_Page.dart';
import 'package:intl/intl.dart';
import '../utility/themed_surface.dart';
import '../utility/linkable_task_text.dart';

class TaskDetailPage extends StatefulWidget {
  final Task task;
  final VoidCallback? onTaskUpdated;

  const TaskDetailPage({super.key, required this.task, this.onTaskUpdated});

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  late Task currentTask;

  @override
  void initState() {
    super.initState();
    currentTask = widget.task;
    taskDataRevision.addListener(_refreshFromTaskStore);
  }

  void _refreshFromTaskStore() {
    if (!mounted) return;
    final latest = getTaskById(currentTask.id);
    if (latest != null) {
      setState(() => currentTask = latest);
    }
  }

  @override
  void dispose() {
    taskDataRevision.removeListener(_refreshFromTaskStore);
    super.dispose();
  }

  Color _getPriorityColor() {
    switch (currentTask.priority) {
      case 'Tinggi':
        return Theme.of(context).colorScheme.error;
      case 'Sedang':
        return Theme.of(context).colorScheme.tertiary;
      case 'Rendah':
        return Theme.of(context).colorScheme.secondary;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  IconData _getPriorityIcon() {
    switch (currentTask.priority) {
      case 'Tinggi':
        return Icons.priority_high;
      case 'Sedang':
        return Icons.remove;
      case 'Rendah':
        return Icons.keyboard_arrow_down;
      default:
        return Icons.help_outline;
    }
  }

  bool _isOverdue() => currentTask.isOverdue();

  Future<void> _toggleTaskStatus() async {
    setState(() {
      toggleTaskStatus(currentTask.id);
      // Update current task object dengan data terbaru
      final updatedTask = getTaskById(currentTask.id);
      if (updatedTask != null) {
        currentTask = updatedTask;
      }
    });

    await _syncTaskReminder(currentTask);
    if (!mounted) return;
    widget.onTaskUpdated?.call();

    NotificationHelper.showInfo(
      context: context,
      message:
          currentTask.isDone
              ? 'Tugas ditandai selesai'
              : 'Tugas ditandai belum selesai',
    );
  }

  void _toggleSubtaskAt(int index) {
    if (index < 0 || index >= currentTask.subtasks.length) return;
    final updatedSubtasks =
        currentTask.subtasks
            .asMap()
            .entries
            .map(
              (entry) =>
                  entry.key == index
                      ? entry.value.copyWith(isDone: !entry.value.isDone)
                      : entry.value.copyWith(),
            )
            .toList();
    if (!updateTaskSubtasks(currentTask.id, updatedSubtasks)) return;
    final latest = getTaskById(currentTask.id);
    if (latest == null || !mounted) return;
    setState(() => currentTask = latest);
    widget.onTaskUpdated?.call();
  }

  Future<void> _syncTaskReminder(Task task) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final enabled =
          preferences.getBool(taskRemindersEnabledPreferenceKey) ?? true;
      await ReminderService.instance.scheduleTaskReminder(
        taskId: task.id,
        title: task.title,
        deadline: task.deadline,
        reminderAt: task.reminderAt,
        reminderOffsetMinutes: task.effectiveReminderMinutesBefore,
        enabled: enabled,
        isCompleted: task.isDone,
      );
    } catch (error) {
      debugPrint('Gagal menyinkronkan pengingat tugas: $error');
    }
  }

  void _deleteTask() {
    showDialog(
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
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: scheme.error,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Hapus tugas?',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tugas "${currentTask.title}" akan dihapus. Tindakan ini tidak dapat dibatalkan.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.error,
                        foregroundColor: scheme.onError,
                      ),
                      onPressed: () async {
                        Navigator.pop(dialogContext);
                        deleteTask(currentTask.id);
                        widget.onTaskUpdated?.call();
                        try {
                          await ReminderService.instance.cancelTaskReminder(
                            currentTask.id,
                          );
                        } catch (error) {
                          debugPrint(
                            'Gagal membatalkan pengingat tugas: $error',
                          );
                        }
                        if (!mounted) return;
                        NotificationHelper.showSuccess(
                          context: context,
                          message:
                              'Tugas "${currentTask.title}" berhasil dihapus',
                        );
                        Navigator.pop(context, true);
                      },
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
  }

  void _editTask() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => EditTaskPage(task: currentTask)),
    );

    if (result == true) {
      // Refresh current task data
      final updatedTask = getTaskById(currentTask.id);
      if (updatedTask != null) {
        setState(() {
          currentTask = updatedTask;
        });
        widget.onTaskUpdated?.call();
      }
    }
  }

  String _formatDate(DateTime date) {
    try {
      return DateFormat('dd MMMM yyyy - HH:mm', 'id_ID').format(date);
    } catch (e) {
      // Fallback jika format Indonesia tidak tersedia
      return DateFormat('dd/MM/yyyy - HH:mm').format(date);
    }
  }

  List<Uint8List> _attachments(Task task) {
    final encoded =
        task.imageBase64List.isNotEmpty
            ? task.imageBase64List
            : [if (task.imageBase64 != null) task.imageBase64!];
    final images = <Uint8List>[];
    for (final image in encoded) {
      try {
        images.add(base64Decode(image));
      } on FormatException {
        continue;
      }
    }
    return images;
  }

  void _showImageViewer(Uint8List image, int position) {
    TaskAttachmentPicker.showPreview(context, image, position: position);
  }

  @override
  Widget build(BuildContext context) {
    final priorityColor = _getPriorityColor();
    final isOverdue = _isOverdue();
    final scheme = Theme.of(context).colorScheme;
    final attachments = _attachments(currentTask);

    return ThemedScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          title: Text(
            'Detail Tugas',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.edit_document, color: scheme.onSurface),
              onPressed: _editTask,
              tooltip: 'Edit Tugas',
            ),
            IconButton(
              icon: Icon(Icons.delete, color: scheme.error),
              onPressed: _deleteTask,
              tooltip: 'Hapus Tugas',
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinkableTaskText(
                    currentTask.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      decoration:
                          currentTask.isDone
                              ? TextDecoration.lineThrough
                              : null,
                    ),
                  ),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _DetailPill(
                        icon: Icons.category_outlined,
                        label: currentTask.category,
                      ),
                      _DetailPill(
                        icon: Icons.calendar_month_outlined,
                        label: _formatDate(currentTask.deadline),
                        color:
                            isOverdue && !currentTask.isDone
                                ? scheme.error
                                : scheme.primary,
                      ),
                      _DetailPill(
                        icon: _getPriorityIcon(),
                        label: currentTask.priority,
                        color: priorityColor,
                      ),
                      _DetailPill(
                        icon:
                            currentTask.taskType == 'Kelompok'
                                ? Icons.groups_outlined
                                : Icons.person_outline,
                        label: currentTask.taskType,
                      ),
                      _DetailPill(
                        icon:
                            currentTask.isDone
                                ? Icons.check_circle_outline
                                : Icons.radio_button_unchecked,
                        label: currentTask.isDone ? 'Selesai' : 'Belum selesai',
                        color:
                            currentTask.isDone
                                ? scheme.secondary
                                : scheme.secondary,
                      ),
                    ],
                  ),
                  SizedBox(height: 22),
                  _DetailSectionCard(
                    title:
                        currentTask.notesOrLink?.isNotEmpty == true
                            ? 'Catatan / tautan pengumpulan'
                            : 'Deskripsi tugas',
                    icon: Icons.notes_outlined,
                    child: LinkableTaskText(
                      currentTask.notesOrLink ?? currentTask.description,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(height: 1.55),
                    ),
                  ),
                  if (currentTask.subtasks.isNotEmpty) ...[
                    SizedBox(height: 16),
                    _DetailSectionCard(
                      title: 'Checklist pengerjaan',
                      icon: Icons.checklist_rounded,
                      child: Column(
                        children:
                            currentTask.subtasks.asMap().entries.map((entry) {
                              final index = entry.key;
                              final subtask = entry.value;
                              return Padding(
                                padding: EdgeInsets.only(bottom: 8),
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: scheme.outlineVariant,
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _toggleSubtaskAt(index),
                                    child: Row(
                                      children: [
                                        Icon(
                                          subtask.isDone
                                              ? Icons.check_circle
                                              : Icons.radio_button_unchecked,
                                          color:
                                              subtask.isDone
                                                  ? scheme.secondary
                                                  : scheme.onSurfaceVariant,
                                          size: 20,
                                        ),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: LinkableTaskText(
                                            subtask.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              decoration:
                                                  subtask.isDone
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null,
                                              color:
                                                  subtask.isDone
                                                      ? scheme.onSurfaceVariant
                                                      : scheme.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                  ],
                  if (attachments.isNotEmpty) ...[
                    SizedBox(height: 16),
                    _DetailSectionCard(
                      title: 'Lampiran (${attachments.length})',
                      icon: Icons.photo_library_outlined,
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children:
                            attachments.asMap().entries.map((entry) {
                              final imageWidth =
                                  ((MediaQuery.sizeOf(context).width - 64) / 2)
                                      .clamp(130.0, 360.0)
                                      .toDouble();
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap:
                                    () => _showImageViewer(
                                      entry.value,
                                      entry.key + 1,
                                    ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: TaskAttachmentPicker.image(
                                    entry.value,
                                    width: imageWidth,
                                    height: 150,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                  ],
                  SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _toggleTaskStatus,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            currentTask.isDone
                                ? scheme.secondaryContainer
                                : scheme.primary,
                        foregroundColor:
                            currentTask.isDone
                                ? scheme.onSecondaryContainer
                                : scheme.onPrimary,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      icon: Icon(
                        currentTask.isDone ? Icons.undo : Icons.check,
                        size: 20,
                      ),
                      label: Text(
                        currentTask.isDone
                            ? 'Tandai Belum Selesai'
                            : 'Tandai Selesai',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _DetailPill({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = color ?? scheme.onSurfaceVariant;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width - 64,
      ),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: foreground.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: foreground),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _DetailSectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ThemedCard(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: scheme.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
