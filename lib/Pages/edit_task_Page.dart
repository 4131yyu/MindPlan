import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utility/category_data.dart';
import '../utility/task_attachment_picker.dart';
import '../utility/task_data.dart';
import '../utility/task_model.dart';
import '../utility/user_session.dart';
import '../utility/notification.dart';
import '../utility/reminder_service.dart';
import '../utility/themed_surface.dart';
import '../utility/page_header.dart';
import '../utility/squash_toggle.dart';
import '../utility/progress_button_content.dart';

class EditTaskPage extends StatefulWidget {
  final Task task;

  const EditTaskPage({super.key, required this.task});

  @override
  State<EditTaskPage> createState() => _EditTaskPageState();
}

class _EditTaskPageState extends State<EditTaskPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _deadlineController;
  late DateTime _deadline;
  late String _priority;
  late String _category;
  late String _taskType;
  int? _reminderMinutesBefore;
  List<Uint8List> _images = [];
  late List<Subtask> _subtasks;
  final TextEditingController _subtaskController = TextEditingController();
  late String _initialTitle;
  late String _initialDescription;
  late DateTime _initialDeadline;
  late String _initialPriority;
  late String _initialCategory;
  late List<Uint8List> _initialImages;
  late List<Subtask> _initialSubtasks;
  bool _isSaving = false;
  bool _saveSucceeded = false;
  bool _lastUnsavedChanges = false;

  bool get _hasUnsavedChanges {
    final currentImages = _images.map(base64Encode).toList();
    final initialImages = _initialImages.map(base64Encode).toList();
    final sameImages = _sameValues(currentImages, initialImages);
    final currentSubtasks =
        _subtasks
            .map((item) => '${item.id}\u0000${item.title}\u0000${item.isDone}')
            .toList();
    final initialSubtasks =
        _initialSubtasks
            .map((item) => '${item.id}\u0000${item.title}\u0000${item.isDone}')
            .toList();
    final sameSubtasks = _sameValues(currentSubtasks, initialSubtasks);
    return _titleController.text != _initialTitle ||
        _descriptionController.text != _initialDescription ||
        _deadline != _initialDeadline ||
        _priority != _initialPriority ||
        _category != _initialCategory ||
        !sameImages ||
        !sameSubtasks;
  }

  bool _sameValues<T>(List<T> first, List<T> second) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }

  Future<bool> _confirmDiscardChanges() async {
    final scheme = Theme.of(context).colorScheme;
    final discard = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => Dialog(
            backgroundColor: scheme.surfaceContainerHigh.withValues(alpha: .96),
            insetPadding: const EdgeInsets.symmetric(horizontal: 24),
            surfaceTintColor: scheme.primary.withValues(alpha: .04),
            child: ThemedCard(
              color: scheme.surfaceContainerHigh.withValues(alpha: .96),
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
                      Icons.warning_amber_rounded,
                      color: scheme.error,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Buang perubahan?',
                    style: Theme.of(
                      dialogContext,
                    ).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Perubahan yang kamu buat belum disimpan. Yakin ingin keluar dari halaman ini?',
                    style: Theme.of(dialogContext).textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: scheme.onSurface,
                        ),
                        child: const Text('Lanjut Edit'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError,
                        ),
                        child: const Text('Buang'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );
    return discard ?? false;
  }

  @override
  void initState() {
    super.initState();
    categoryDataRevision.addListener(_handleCategoryDataChanged);
    unawaited(bindCurrentUserCategorySync());
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController = TextEditingController(
      text: widget.task.description,
    );
    _deadline = widget.task.deadline;
    _deadlineController = TextEditingController(
      text: _formatDeadline(_deadline),
    );
    _priority = widget.task.priority;
    _category = widget.task.category;
    _taskType = widget.task.taskType;
    _reminderMinutesBefore = widget.task.effectiveReminderMinutesBefore;
    _subtasks = widget.task.subtasks.map((item) => item.copyWith()).toList();
    if (!taskCategories.contains(_category)) taskCategories.add(_category);
    for (final encodedImage in widget.task.imageBase64List) {
      try {
        _images.add(base64Decode(encodedImage));
      } on FormatException {
        continue;
      }
    }
    if (_images.isEmpty && widget.task.imageBase64 != null) {
      try {
        _images = [base64Decode(widget.task.imageBase64!)];
      } on FormatException {
        _images.clear();
      }
    }
    _initialTitle = _titleController.text;
    _initialDescription = _descriptionController.text;
    _initialDeadline = _deadline;
    _initialPriority = _priority;
    _initialCategory = _category;
    _initialImages = _images.map(Uint8List.fromList).toList();
    _initialSubtasks = _subtasks.map((item) => item.copyWith()).toList();
    _lastUnsavedChanges = _hasUnsavedChanges;
    _titleController.addListener(_handleTextChanged);
    _descriptionController.addListener(_handleTextChanged);
  }

  void _handleCategoryDataChanged() {
    if (mounted) setState(() {});
  }

  void _handleTextChanged() {
    final hasChanges = _hasUnsavedChanges;
    if (hasChanges == _lastUnsavedChanges) return;
    _lastUnsavedChanges = hasChanges;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    categoryDataRevision.removeListener(_handleCategoryDataChanged);
    _titleController.removeListener(_handleTextChanged);
    _descriptionController.removeListener(_handleTextChanged);
    _titleController.dispose();
    _descriptionController.dispose();
    _deadlineController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    final category = await showDialog<String>(
      context: context,
      builder: (_) => const _AddCategoryDialog(),
    );
    if (category == null || !mounted) return;
    final added = await addTaskCategory(category);
    if (!mounted) return;
    if (added) {
      setState(() => _category = category.trim());
    } else {
      NotificationHelper.showWarning(
        context: context,
        message: 'Kategori sudah ada atau tidak valid.',
      );
    }
  }

  Future<void> _selectDeadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate:
          _deadline.isBefore(DateTime(now.year, now.month, now.day))
              ? DateTime(now.year, now.month, now.day)
              : _deadline,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
    );
    if (time == null || !mounted) return;
    setState(() {
      _deadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _deadlineController.text = _formatDeadline(_deadline);
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    if (_images.length > maxTaskImageCount) {
      NotificationHelper.showWarning(
        context: context,
        message: 'Lampiran tugas maksimal $maxTaskImageCount gambar.',
      );
      return;
    }
    final encodedImages = _images.map(base64Encode).toList();
    if (taskImageBase64PayloadBytes(encodedImages) > maxTaskImageBase64Bytes) {
      NotificationHelper.showError(
        context: context,
        message:
            'Total ukuran lampiran terlalu besar. Maksimal sekitar 700 KB per tugas. Hapus atau perkecil beberapa gambar lalu coba lagi.',
      );
      return;
    }
    setState(() {
      _isSaving = true;
      _saveSucceeded = false;
    });
    var cloudSynced = true;
    try {
      final saved = await keepProgressVisible(() async {
        final updatedTask = Task.safe(
          id: widget.task.id,
          userId:
              widget.task.userId.isEmpty
                  ? UserSession.instance.userId
                  : widget.task.userId,
          title: _titleController.text,
          description: _descriptionController.text,
          notesOrLink:
              _descriptionController.text.trim().isEmpty
                  ? null
                  : _descriptionController.text,
          deadline: _deadline,
          priority: _priority,
          category: _category,
          courseName: _category,
          taskType: _taskType,
          reminderMinutesBefore: _reminderMinutesBefore,
          subtasks: _subtasks,
          imageBase64List: encodedImages,
          createdAt: widget.task.createdAt,
          completedAt: widget.task.completedAt,
          isDone: widget.task.isDone,
        );
        if (!updateTask(widget.task.id, updatedTask)) {
          if (mounted) {
            NotificationHelper.showError(
              context: context,
              message: 'Tugas gagal diperbarui.',
            );
          }
          return false;
        }
        try {
          await _syncTaskReminder(updatedTask);
        } catch (error) {
          debugPrint('Gagal menjadwalkan pengingat tugas: $error');
        }
        cloudSynced = await syncTaskToCloud(
          updatedTask,
        ).timeout(const Duration(seconds: 8), onTimeout: () => false);
        return true;
      }());
      if (!saved || !mounted) return;
      if (!cloudSynced) {
        NotificationHelper.showWarning(
          context: context,
          message:
              'Perubahan tersimpan di perangkat, tetapi sinkronisasi Cloud gagal atau tertunda. Periksa koneksi internet dan akunmu.',
        );
      }
      setState(() => _saveSucceeded = true);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      refreshCurrentUserTasks();
      Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _syncTaskReminder(Task task) async {
    final preferences = await SharedPreferences.getInstance();
    final remindersEnabled =
        preferences.getBool(taskRemindersEnabledPreferenceKey) ?? true;
    await ReminderService.instance.scheduleTaskReminder(
      taskId: task.id,
      title: task.title,
      deadline: task.deadline,
      reminderAt: task.reminderAt,
      reminderOffsetMinutes: task.effectiveReminderMinutesBefore,
      enabled: remindersEnabled,
      isCompleted: task.isDone,
      requestPermission: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: !_hasUnsavedChanges || _isSaving,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _isSaving || !_hasUnsavedChanges) return;
        final navigator = Navigator.of(context);
        final discard = await _confirmDiscardChanges();
        if (discard && context.mounted) {
          _isSaving = true;
          navigator.pop();
        }
      },
      child: ThemedScaffoldBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: true,
          appBar: const MindPlanPageHeader(title: 'Edit Tugas'),
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      20,
                      20,
                      MediaQuery.viewInsetsOf(context).bottom + 32,
                    ),
                    children: [
                      Text(
                        'Perbarui tugas',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pastikan detail dan deadline masih relevan.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _FormSection(
                        title: 'Informasi utama',
                        icon: Icons.edit_note_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Judul tugas'),
                            TextFormField(
                              controller: _titleController,
                              maxLength: 100,
                              textCapitalization: TextCapitalization.sentences,
                              validator: _validateTitle,
                              decoration: _decoration(
                                context,
                                'Contoh: Buat laporan praktikum',
                                Icons.assignment_outlined,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _label('Deskripsi'),
                            TextFormField(
                              controller: _descriptionController,
                              minLines: 3,
                              maxLines: 5,
                              maxLength: 500,
                              textCapitalization: TextCapitalization.sentences,
                              validator: _validateDescription,
                              decoration: _decoration(
                                context,
                                'Tuliskan detail atau instruksi tugas',
                                Icons.notes_outlined,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _label('Kategori'),
                            DropdownButtonFormField<String>(
                              initialValue: _category,
                              isExpanded: true,
                              items:
                                  taskCategories
                                      .map(
                                        (item) => DropdownMenuItem(
                                          value: item,
                                          child: Text(
                                            item,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (value) => setState(() => _category = value!),
                              decoration: _decoration(
                                context,
                                'Pilih kategori',
                                Icons.school_outlined,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  onPressed: _addCategory,
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _FormSection(
                        title: 'Jadwal & prioritas',
                        icon: Icons.calendar_month_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Deadline'),
                            TextFormField(
                              controller: _deadlineController,
                              readOnly: true,
                              onTap: _selectDeadline,
                              decoration: _decoration(
                                context,
                                'Pilih tanggal dan waktu',
                                Icons.event_outlined,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _label('Prioritas'),
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(
                                  value: 'Rendah',
                                  label: Text('Rendah'),
                                  icon: Icon(Icons.keyboard_arrow_down),
                                ),
                                ButtonSegment(
                                  value: 'Sedang',
                                  label: Text('Sedang'),
                                  icon: Icon(Icons.remove),
                                ),
                                ButtonSegment(
                                  value: 'Tinggi',
                                  label: Text('Tinggi'),
                                  icon: Icon(Icons.priority_high),
                                ),
                              ],
                              selected: {_priority},
                              onSelectionChanged:
                                  (value) =>
                                      setState(() => _priority = value.first),
                            ),
                            const SizedBox(height: 12),
                            _label('Jenis tugas'),
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(
                                  value: 'Individu',
                                  label: Text('Individu'),
                                  icon: Icon(Icons.person_outline),
                                ),
                                ButtonSegment(
                                  value: 'Kelompok',
                                  label: Text('Kelompok'),
                                  icon: Icon(Icons.groups_outlined),
                                ),
                              ],
                              selected: {_taskType},
                              onSelectionChanged:
                                  (value) =>
                                      setState(() => _taskType = value.first),
                            ),
                            const SizedBox(height: 12),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.notifications_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              title: const Text('Pengingat Tugas'),
                              subtitle: Text(
                                _reminderMinutesBefore == null
                                    ? 'Tidak aktif'
                                    : 'Pilih waktu pengingat sebelum deadline.',
                              ),
                              trailing: SquashToggle(
                                semanticLabel: 'Pengingat Tugas',
                                value: _reminderMinutesBefore != null,
                                onChanged:
                                    (enabled) => setState(() {
                                      _reminderMinutesBefore =
                                          enabled ? 15 : null;
                                    }),
                              ),
                            ),
                            if (_reminderMinutesBefore != null)
                              DropdownButtonFormField<int?>(
                                initialValue: _reminderMinutesBefore,
                                isExpanded: true,
                                decoration: _decoration(
                                  context,
                                  'Pilih waktu pengingat',
                                  Icons.notifications_outlined,
                                ),
                                items: [
                                  if (_reminderMinutesBefore != null &&
                                      !const [
                                        0,
                                        15,
                                        60,
                                        1440,
                                      ].contains(_reminderMinutesBefore))
                                    DropdownMenuItem<int?>(
                                      value: _reminderMinutesBefore,
                                      child: Text(
                                        'Pengingat tersimpan ($_reminderMinutesBefore menit)',
                                      ),
                                    ),
                                  const DropdownMenuItem<int?>(
                                    value: 0,
                                    child: Text('Tepat Waktu'),
                                  ),
                                  const DropdownMenuItem<int?>(
                                    value: 15,
                                    child: Text('15 Menit Sebelumnya'),
                                  ),
                                  const DropdownMenuItem<int?>(
                                    value: 60,
                                    child: Text('1 Jam Sebelumnya'),
                                  ),
                                  const DropdownMenuItem<int?>(
                                    value: 1440,
                                    child: Text('1 Hari Sebelumnya'),
                                  ),
                                ],
                                onChanged:
                                    (value) => setState(
                                      () => _reminderMinutesBefore = value,
                                    ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _FormSection(
                        title: 'Detail tambahan',
                        icon: Icons.tune_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Sub-tugas'),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _subtaskController,
                                    decoration: _decoration(
                                      context,
                                      'Tambah langkah pengerjaan',
                                      Icons.checklist_outlined,
                                    ),
                                    onSubmitted: (_) => _addSubtask(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: _addSubtask,
                                  style: IconButton.styleFrom(
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: .12),
                                    foregroundColor:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                            ..._subtasks.asMap().entries.map(
                              (entry) => Container(
                                margin: const EdgeInsets.only(top: 8),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color:
                                        Theme.of(
                                          context,
                                        ).colorScheme.outlineVariant,
                                  ),
                                ),
                                child: ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.checklist_outlined),
                                  title: Text(entry.value.title),
                                  trailing: IconButton(
                                    tooltip: 'Hapus sub-tugas',
                                    onPressed:
                                        () => setState(
                                          () => _subtasks.removeAt(entry.key),
                                        ),
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color:
                                          Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            TaskAttachmentPicker(
                              images: _images,
                              onChanged:
                                  (images) => setState(() => _images = images),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      FilledButton(
                        onPressed: _isSaving ? null : _save,
                        style: FilledButton.styleFrom(
                          animationDuration: const Duration(milliseconds: 280),
                          backgroundColor:
                              _saveSucceeded
                                  ? Theme.of(
                                    context,
                                  ).colorScheme.tertiaryContainer
                                  : Theme.of(context).colorScheme.primary,
                          foregroundColor:
                              _saveSucceeded
                                  ? Theme.of(
                                    context,
                                  ).colorScheme.onTertiaryContainer
                                  : Theme.of(context).colorScheme.onPrimary,
                          minimumSize: const Size.fromHeight(52),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: ProgressButtonContent(
                          isLoading: _isSaving,
                          isSuccess: _saveSucceeded,
                          label: 'Simpan perubahan',
                          loadingLabel: 'Memperbarui...',
                          successLabel: 'Tersimpan',
                          icon: Icons.save_outlined,
                          labelStyle: TextStyle(
                            color:
                                _saveSucceeded
                                    ? Theme.of(
                                      context,
                                    ).colorScheme.onTertiaryContainer
                                    : Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _addSubtask() {
    final title = _subtaskController.text.trim();
    if (title.isEmpty) return;
    setState(() {
      _subtasks.add(
        Subtask(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title,
        ),
      );
      _subtaskController.clear();
    });
  }

  String _formatDeadline(DateTime value) =>
      DateFormat('EEEE, dd MMMM yyyy · HH:mm', 'id_ID').format(value);
}

class _AddCategoryDialog extends StatefulWidget {
  const _AddCategoryDialog();

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ThemedAlertDialog(
    title: const Text('Kategori baru'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLength: 50,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(hintText: 'Contoh: Basis Data'),
      onSubmitted: (value) => Navigator.pop(context, value),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text),
        child: const Text('Tambah'),
      ),
    ],
  );
}

class _FormSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _FormSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ThemedCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: scheme.onPrimaryContainer, size: 19),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

Widget _label(String value) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
);

InputDecoration _decoration(BuildContext context, String hint, IconData icon) =>
    InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
    );

String? _validateTitle(String? value) =>
    (value?.trim().length ?? 0) < 3 ? 'Judul minimal 3 karakter.' : null;

String? _validateDescription(String? value) =>
    (value?.trim().length ?? 0) < 10 ? 'Deskripsi minimal 10 karakter.' : null;
