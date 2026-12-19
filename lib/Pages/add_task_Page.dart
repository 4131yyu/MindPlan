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
import '../utility/app_tour_service.dart';

class AddTaskPage extends StatefulWidget {
  const AddTaskPage({super.key});

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final _tourScrollController = ScrollController();
  final _deadlineTourKey = GlobalKey();
  final _attachmentTourKey = GlobalKey();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _deadlineController = TextEditingController();
  DateTime? _deadline;
  String _priority = 'Sedang';
  String _taskType = 'Individu';
  int? _reminderMinutesBefore;
  String _category = 'Lainnya';
  List<Uint8List> _images = [];
  final List<Subtask> _subtasks = [];
  final TextEditingController _subtaskController = TextEditingController();
  bool _isSaving = false;
  bool _saveSucceeded = false;
  bool _lastUnsavedChanges = false;
  bool _tourStartRequested = false;

  bool get _hasUnsavedChanges =>
      _titleController.text.trim().isNotEmpty ||
      _descriptionController.text.trim().isNotEmpty ||
      _deadline != null ||
      _priority != 'Sedang' ||
      _category != 'Lainnya' ||
      _images.isNotEmpty ||
      _subtasks.isNotEmpty;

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
    _lastUnsavedChanges = _hasUnsavedChanges;
    _titleController.addListener(_handleTextChanged);
    _descriptionController.addListener(_handleTextChanged);
    categoryDataRevision.addListener(_handleCategoryDataChanged);
    unawaited(bindCurrentUserCategorySync());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (mounted) _maybeStartTour();
    });
  }

  void _maybeStartTour() {
    if (!mounted ||
        _tourStartRequested ||
        _deadlineTourKey.currentContext == null) {
      return;
    }
    _tourStartRequested = true;
    unawaited(
      AppTourService.startIfNeeded(
        context: context,
        page: AppTourService.addTask,
        steps: [
          AppTourStep(
            id: 'add_task_schedule',
            key: _deadlineTourKey,
            title: 'Tenggat dan Pengingat',
            description:
                'Atur tanggal, waktu tenggat, dan kapan pengingat tugas dikirim.',
          ),
          AppTourStep(
            id: 'add_task_attachments',
            key: _attachmentTourKey,
            title: 'Lampiran Gambar',
            description:
                'Tambahkan hingga lima foto dari kamera, galeri, atau dengan drag-and-drop.',
            alignment: ContentAlign.top,
          ),
        ],
        beforeFocus: (step) async {
          if (step.id != 'add_task_attachments') return;
          if (_tourScrollController.hasClients) {
            await _tourScrollController.animateTo(
              _tourScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
            );
          }
          await WidgetsBinding.instance.endOfFrame;
          final targetContext = _attachmentTourKey.currentContext;
          if (targetContext != null && targetContext.mounted) {
            await Scrollable.ensureVisible(
              targetContext,
              duration: const Duration(milliseconds: 220),
              alignment: .5,
              curve: Curves.easeOutCubic,
            );
          }
        },
      ),
    );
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
    _tourScrollController.dispose();
    super.dispose();
  }

  Future<void> _selectDeadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime:
          _deadline == null
              ? const TimeOfDay(hour: 23, minute: 59)
              : TimeOfDay.fromDateTime(_deadline!),
    );
    if (time == null || !mounted) return;
    final selectedDeadline = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      _deadline = selectedDeadline;
      _deadlineController.text = DateFormat(
        'EEEE, dd MMMM yyyy · HH:mm',
        'id_ID',
      ).format(selectedDeadline);
    });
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

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    if (_deadline == null) {
      NotificationHelper.showWarning(
        context: context,
        message: 'Pilih tanggal dan waktu deadline.',
      );
      return;
    }
    if (_deadline!.isBefore(DateTime.now())) {
      NotificationHelper.showWarning(
        context: context,
        message: 'Deadline tidak boleh di masa lalu.',
      );
      return;
    }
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
        final task = Task.safe(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          userId: UserSession.instance.userId,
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
        );
        if (!addTask(task)) {
          if (mounted) {
            NotificationHelper.showError(
              context: context,
              message: 'Tugas gagal disimpan. Coba lagi.',
            );
          }
          return false;
        }
        try {
          await _syncTaskReminder(task);
        } catch (error) {
          debugPrint('Gagal menjadwalkan pengingat tugas: $error');
        }
        cloudSynced = await syncTaskToCloud(
          task,
        ).timeout(const Duration(seconds: 8), onTimeout: () => false);
        return true;
      }());
      if (!saved || !mounted) return;
      if (!cloudSynced) {
        NotificationHelper.showWarning(
          context: context,
          message:
              'Tugas tersimpan di perangkat, tetapi sinkronisasi Cloud gagal atau tertunda. Periksa koneksi internet dan akunmu.',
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
          appBar: const MindPlanPageHeader(title: 'Tugas Baru'),
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    controller: _tourScrollController,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      20,
                      20,
                      MediaQuery.viewInsetsOf(context).bottom + 32,
                    ),
                    children: [
                      const _FormIntro(
                        title: 'Catat sebelum lupa',
                        subtitle:
                            'Lengkapi detail agar tugas lebih mudah dipantau.',
                      ),
                      const SizedBox(height: 24),
                      _FormSection(
                        title: 'Informasi utama',
                        icon: Icons.edit_note_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FormLabel('Judul tugas'),
                            TextFormField(
                              controller: _titleController,
                              autofocus: true,
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.next,
                              maxLength: 100,
                              validator: _validateTitle,
                              decoration: _inputDecoration(
                                context,
                                'Contoh: Buat laporan praktikum',
                                Icons.assignment_outlined,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _FormLabel('Deskripsi'),
                            TextFormField(
                              controller: _descriptionController,
                              minLines: 3,
                              maxLines: 5,
                              maxLength: 500,
                              textCapitalization: TextCapitalization.sentences,
                              validator: _validateDescription,
                              decoration: _inputDecoration(
                                context,
                                'Tuliskan detail atau instruksi tugas',
                                Icons.notes_outlined,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _FormLabel('Kategori'),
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
                              decoration: _inputDecoration(
                                context,
                                'Pilih kategori',
                                Icons.school_outlined,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  tooltip: 'Tambah kategori',
                                  onPressed: _addCategory,
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        key: _deadlineTourKey,
                        padding: EdgeInsets.zero,
                        child: _FormSection(
                          title: 'Jadwal & prioritas',
                          icon: Icons.calendar_month_outlined,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _FormLabel('Deadline'),
                              TextFormField(
                                controller: _deadlineController,
                                readOnly: true,
                                onTap: _selectDeadline,
                                validator:
                                    (value) =>
                                        value == null || value.isEmpty
                                            ? 'Deadline wajib dipilih.'
                                            : null,
                                decoration: _inputDecoration(
                                  context,
                                  'Pilih tanggal dan waktu',
                                  Icons.event_outlined,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _FormLabel('Prioritas'),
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
                              _FormLabel('Jenis tugas'),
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
                                  decoration: _inputDecoration(
                                    context,
                                    'Waktu pengingat',
                                    Icons.notifications_active_outlined,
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
                      ),
                      const SizedBox(height: 16),
                      _FormSection(
                        title: 'Detail tambahan',
                        icon: Icons.tune_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FormLabel('Sub-tugas (opsional)'),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _subtaskController,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    decoration: _inputDecoration(
                                      context,
                                      'Contoh: Cari referensi jurnal',
                                      Icons.checklist_outlined,
                                    ),
                                    onSubmitted: (_) => _addSubtask(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: _addSubtask,
                                  tooltip: 'Tambah sub-tugas',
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
                            Padding(
                              key: _attachmentTourKey,
                              padding: EdgeInsets.zero,
                              child: TaskAttachmentPicker(
                                images: _images,
                                onChanged:
                                    (images) =>
                                        setState(() => _images = images),
                              ),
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
                          label: 'Simpan tugas',
                          loadingLabel: 'Menyimpan...',
                          successLabel: 'Tersimpan',
                          icon: Icons.check,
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

class _FormIntro extends StatelessWidget {
  final String title;
  final String subtitle;

  const _FormIntro({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _FormLabel extends StatelessWidget {
  final String value;

  const _FormLabel(this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}

InputDecoration _inputDecoration(
  BuildContext context,
  String hint,
  IconData icon,
) => InputDecoration(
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
    borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
  ),
);

String? _validateTitle(String? value) {
  final title = value?.trim() ?? '';
  if (title.length < 3) return 'Judul minimal 3 karakter.';
  return null;
}

String? _validateDescription(String? value) {
  final description = value?.trim() ?? '';
  if (description.length < 10) return 'Deskripsi minimal 10 karakter.';
  return null;
}
