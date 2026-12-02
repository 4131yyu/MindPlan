const String taskRemindersEnabledPreferenceKey = 'mindplan.reminders.enabled';

class Subtask {
  final String id;
  final String title;
  bool isDone;

  Subtask({required this.id, required this.title, this.isDone = false});

  Subtask copyWith({String? id, String? title, bool? isDone}) {
    return Subtask(
      id: id ?? this.id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'title': title, 'isDone': isDone};
  }

  factory Subtask.fromJson(Map<String, dynamic> json) {
    return Subtask(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      isDone: json['isDone'] == true,
    );
  }
}

enum RecurrenceType { none, daily, weekly, monthly, yearly }

class Recurrence {
  final RecurrenceType type;
  final int interval; // e.g., every 2 weeks = interval 2, weekly
  final List<int>? daysOfWeek; // for weekly: 1=Mon, 7=Sun
  final int? dayOfMonth; // for monthly
  final DateTime? endDate; // optional end date
  int occurrences; // count of occurrences generated

  Recurrence({
    this.type = RecurrenceType.none,
    this.interval = 1,
    this.daysOfWeek,
    this.dayOfMonth,
    this.endDate,
    this.occurrences = 0,
  });

  bool get isRecurring => type != RecurrenceType.none;

  DateTime? getNextOccurrence(DateTime from) {
    if (!isRecurring) return null;
    if (endDate != null && from.isAfter(endDate!)) return null;

    switch (type) {
      case RecurrenceType.daily:
        return from.add(Duration(days: interval));
      case RecurrenceType.weekly:
        if (daysOfWeek == null || daysOfWeek!.isEmpty) {
          return from.add(Duration(days: 7 * interval));
        }
        final currentWeekday = from.weekday; // 1=Mon, 7=Sun
        final sortedDays = List<int>.from(daysOfWeek!)..sort();
        int? nextDay;
        for (final day in sortedDays) {
          if (day > currentWeekday ||
              (day == currentWeekday && from.hour < 23)) {
            nextDay = day;
            break;
          }
        }
        if (nextDay == null) {
          nextDay = sortedDays.first;
          return from.add(
            Duration(days: (7 - currentWeekday + nextDay) + (interval - 1) * 7),
          );
        }
        return from.add(Duration(days: nextDay - currentWeekday));
      case RecurrenceType.monthly:
        final targetDay = dayOfMonth ?? from.day;
        var next = DateTime(from.year, from.month + interval, targetDay);
        // Handle month overflow (e.g., Jan 31 + 1 month = Feb 28/29)
        while (next.day != targetDay && next.month == from.month + interval) {
          next = next.subtract(const Duration(days: 1));
        }
        return next;
      case RecurrenceType.yearly:
        return DateTime(from.year + interval, from.month, from.day);
      case RecurrenceType.none:
        return null;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.index,
      'interval': interval,
      'daysOfWeek': daysOfWeek,
      'dayOfMonth': dayOfMonth,
      'endDate': endDate?.toIso8601String(),
      'occurrences': occurrences,
    };
  }

  factory Recurrence.fromJson(Map<String, dynamic> json) {
    return Recurrence(
      type: RecurrenceType.values[json['type']?.toInt() ?? 0],
      interval: json['interval']?.toInt() ?? 1,
      daysOfWeek:
          json['daysOfWeek'] is List
              ? List<int>.from(json['daysOfWeek'])
              : null,
      dayOfMonth: json['dayOfMonth']?.toInt(),
      endDate:
          json['endDate'] != null
              ? DateTime.tryParse(json['endDate']?.toString() ?? '')
              : null,
      occurrences: json['occurrences']?.toInt() ?? 0,
    );
  }

  Recurrence copyWith({
    RecurrenceType? type,
    int? interval,
    List<int>? daysOfWeek,
    int? dayOfMonth,
    DateTime? endDate,
    int? occurrences,
  }) {
    return Recurrence(
      type: type ?? this.type,
      interval: interval ?? this.interval,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      endDate: endDate ?? this.endDate,
      occurrences: occurrences ?? this.occurrences,
    );
  }
}

class Task {
  final String id;
  final String userId;
  final String title;
  final String description;
  final DateTime deadline;
  final String priority;
  final String category;
  final String courseName;
  final String? imageBase64;
  final List<String> imageBase64List;
  final DateTime createdAt;
  DateTime? completedAt;
  bool isDone;

  // Phase 2: New fields
  final List<Subtask> subtasks;
  final List<String> tags;
  final Recurrence recurrence;
  final String? notes; // Additional notes separate from description
  final DateTime? reminderAt; // Custom reminder time
  final String taskType;
  final int? reminderOffsetMinutes;
  final int? reminderMinutesBefore;
  final String? notesOrLink;
  List<Subtask> get subTasks => subtasks;

  Task({
    required this.id,
    this.userId = '',
    required this.title,
    required this.description,
    required this.deadline,
    required this.priority,
    required this.category,
    String? courseName,
    this.imageBase64,
    List<String>? imageBase64List,
    DateTime? createdAt,
    this.completedAt,
    this.isDone = false,
    List<Subtask>? subtasks,
    List<String>? tags,
    Recurrence? recurrence,
    this.notes,
    this.reminderAt,
    this.taskType = 'Individu',
    int? reminderOffsetMinutes,
    int? reminderMinutesBefore,
    this.notesOrLink,
  }) : imageBase64List = List.unmodifiable(
         (imageBase64List ?? [if (imageBase64 != null) imageBase64])
             .where((image) => image.trim().isNotEmpty)
             .take(3),
       ),
       subtasks = List.unmodifiable(subtasks ?? []),
       tags = List.unmodifiable(tags ?? []),
       recurrence = recurrence ?? Recurrence(),
       createdAt = createdAt ?? DateTime.now(),
       courseName = courseName ?? category,
       reminderOffsetMinutes = reminderOffsetMinutes ?? reminderMinutesBefore,
       reminderMinutesBefore = reminderMinutesBefore ?? reminderOffsetMinutes;

  factory Task.safe({
    required String id,
    String userId = '',
    required String title,
    required String description,
    DateTime? deadline,
    required String priority,
    String category = 'Lainnya',
    String? courseName,
    String? imageBase64,
    List<String>? imageBase64List,
    DateTime? createdAt,
    DateTime? completedAt,
    bool isDone = false,
    List<Subtask>? subtasks,
    List<String>? tags,
    Recurrence? recurrence,
    String? notes,
    DateTime? reminderAt,
    String taskType = 'Individu',
    int? reminderOffsetMinutes,
    int? reminderMinutesBefore,
    String? notesOrLink,
  }) {
    if (deadline == null) {
      throw ArgumentError('Deadline tidak boleh null');
    }
    if (id.trim().isEmpty) {
      throw ArgumentError('ID tidak boleh kosong');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError('Judul tidak boleh kosong');
    }
    if (priority.trim().isEmpty) {
      throw ArgumentError('Prioritas tidak boleh kosong');
    }

    return Task(
      id: id.trim(),
      userId: userId,
      title: title.trim(),
      description: description.trim(),
      deadline: deadline,
      priority: priority.trim(),
      category: category.trim().isEmpty ? 'Lainnya' : category.trim(),
      courseName: courseName,
      imageBase64:
          imageBase64?.trim().isEmpty ?? true ? null : imageBase64!.trim(),
      imageBase64List: imageBase64List,
      createdAt: createdAt,
      completedAt: isDone ? completedAt : null,
      isDone: isDone,
      subtasks: subtasks,
      tags: tags,
      recurrence: recurrence,
      notes: notes?.trim().isEmpty ?? true ? null : notes!.trim(),
      reminderAt: reminderAt,
      taskType: taskType,
      reminderOffsetMinutes: reminderOffsetMinutes,
      reminderMinutesBefore: reminderMinutesBefore,
      notesOrLink: notesOrLink,
    );
  }

  factory Task.withDefaultDeadline({
    required String id,
    String userId = '',
    required String title,
    required String description,
    DateTime? deadline,
    required String priority,
    String category = 'Lainnya',
    String? imageBase64,
    List<String>? imageBase64List,
    String? courseName,
    String? taskType,
    int? reminderOffsetMinutes,
    int? reminderMinutesBefore,
    String? notesOrLink,
    DateTime? createdAt,
    DateTime? completedAt,
    bool isDone = false,
    List<Subtask>? subtasks,
    List<String>? tags,
    Recurrence? recurrence,
    String? notes,
    DateTime? reminderAt,
  }) {
    return Task.safe(
      id: id,
      userId: userId,
      title: title,
      description: description,
      deadline: deadline ?? DateTime.now(),
      priority: priority,
      category: category,
      courseName: courseName,
      imageBase64: imageBase64,
      imageBase64List: imageBase64List,
      createdAt: createdAt,
      completedAt: completedAt,
      isDone: isDone,
      subtasks: subtasks,
      tags: tags,
      recurrence: recurrence,
      notes: notes,
      reminderAt: reminderAt,
      taskType: taskType ?? 'Individu',
      reminderOffsetMinutes: reminderOffsetMinutes,
      reminderMinutesBefore: reminderMinutesBefore,
      notesOrLink: notesOrLink,
    );
  }

  bool isValid() {
    try {
      if (id.isEmpty || title.isEmpty || priority.isEmpty) {
        return false;
      }
      if (!['Tinggi', 'Sedang', 'Rendah'].contains(priority)) {
        return false;
      }
      if (category.isEmpty ||
          !['Individu', 'Kelompok'].contains(taskType) ||
          (effectiveReminderMinutesBefore != null &&
              effectiveReminderMinutesBefore! < 0)) {
        return false;
      }
      final tenYearsAgo = DateTime.now().subtract(
        const Duration(days: 365 * 10),
      );
      if (deadline.isBefore(tenYearsAgo)) return false;
      final hundredYearsLater = DateTime.now().add(
        const Duration(days: 365 * 100),
      );
      if (deadline.isAfter(hundredYearsLater)) return false;
      return true;
    } catch (e) {
      return false;
    }
  }

  int? get effectiveReminderMinutesBefore =>
      reminderMinutesBefore ?? reminderOffsetMinutes;

  int get reminderNotificationId {
    var hash = 0x811c9dc5 & 0x7fffffff;
    for (final unit in id.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  DateTime? get effectiveReminderAt =>
      effectiveReminderMinutesBefore == null
          ? reminderAt
          : deadline.subtract(
            Duration(minutes: effectiveReminderMinutesBefore!),
          );

  bool isToday() {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final taskDate = DateTime(deadline.year, deadline.month, deadline.day);
      return taskDate.isAtSameMomentAs(today);
    } catch (e) {
      return false;
    }
  }

  bool isOverdue() {
    try {
      if (isDone) return false;
      return deadline.isBefore(DateTime.now());
    } catch (e) {
      return false;
    }
  }

  int getPriorityLevel() {
    switch (priority) {
      case 'Tinggi':
        return 3;
      case 'Sedang':
        return 2;
      case 'Rendah':
        return 1;
      default:
        return 0;
    }
  }

  String getStatusString() {
    if (isDone) return 'Selesai';
    if (isOverdue()) return 'Terlambat';
    if (isToday()) return 'Hari Ini';
    return 'Pending';
  }

  String getRelativeDays() {
    try {
      if (!isValid()) return 'Invalid';
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final taskDate = DateTime(deadline.year, deadline.month, deadline.day);
      final difference = taskDate.difference(today).inDays;
      if (difference == 0) return 'Hari ini';
      if (difference == 1) return 'Besok';
      if (difference == -1) return 'Kemarin';
      if (difference > 1) return '$difference hari lagi';
      return '${difference.abs()} hari lalu';
    } catch (e) {
      return 'Error';
    }
  }

  // Subtask progress
  double get subtaskProgress {
    if (subtasks.isEmpty) return 0.0;
    final done = subtasks.where((s) => s.isDone).length;
    return done / subtasks.length;
  }

  int get completedSubtasksCount => subtasks.where((s) => s.isDone).length;
  int get totalSubtasksCount => subtasks.length;

  // Check if all subtasks done
  bool get allSubtasksDone =>
      subtasks.isNotEmpty && subtasks.every((s) => s.isDone);

  Task copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    DateTime? deadline,
    String? priority,
    String? category,
    String? courseName,
    String? imageBase64,
    List<String>? imageBase64List,
    DateTime? createdAt,
    DateTime? completedAt,
    bool? isDone,
    List<Subtask>? subtasks,
    List<String>? tags,
    Recurrence? recurrence,
    String? notes,
    DateTime? reminderAt,
    String? taskType,
    int? reminderOffsetMinutes,
    int? reminderMinutesBefore,
    String? notesOrLink,
  }) {
    return Task(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      courseName: courseName ?? this.courseName,
      imageBase64: imageBase64 ?? this.imageBase64,
      imageBase64List: imageBase64List ?? this.imageBase64List,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      isDone: isDone ?? this.isDone,
      subtasks: subtasks ?? this.subtasks,
      tags: tags ?? this.tags,
      recurrence: recurrence ?? this.recurrence,
      notes: notes ?? this.notes,
      reminderAt: reminderAt ?? this.reminderAt,
      taskType: taskType ?? this.taskType,
      reminderOffsetMinutes:
          reminderOffsetMinutes ??
          reminderMinutesBefore ??
          this.reminderOffsetMinutes,
      reminderMinutesBefore:
          reminderMinutesBefore ??
          reminderOffsetMinutes ??
          this.reminderMinutesBefore,
      notesOrLink: notesOrLink ?? this.notesOrLink,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'deadline': deadline.toIso8601String(),
      'priority': priority,
      'category': category,
      'courseName': courseName,
      'imageBase64': imageBase64,
      'imageBase64List': imageBase64List,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'isDone': isDone,
      'subtasks': subtasks.map((s) => s.toJson()).toList(),
      'tags': tags,
      'recurrence': recurrence.toJson(),
      'notes': notes,
      'reminderAt': reminderAt?.toIso8601String(),
      'taskType': taskType,
      'reminderOffsetMinutes': reminderOffsetMinutes,
      'reminderMinutesBefore': reminderMinutesBefore,
      'notesOrLink': notesOrLink,
    };
  }

  factory Task.fromJson(Map<String, dynamic> json) {
    final deadline = DateTime.tryParse(json['deadline']?.toString() ?? '');
    if (deadline == null) {
      throw const FormatException('Deadline tugas tidak valid');
    }

    return Task(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      deadline: deadline,
      priority: json['priority']?.toString() ?? 'Sedang',
      category: json['category']?.toString() ?? 'Lainnya',
      courseName:
          json['courseName']?.toString() ?? json['category']?.toString(),
      imageBase64: json['imageBase64']?.toString(),
      imageBase64List:
          json['imageBase64List'] is List
              ? List<String>.from(json['imageBase64List'])
              : null,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? deadline,
      completedAt: DateTime.tryParse(json['completedAt']?.toString() ?? ''),
      isDone: json['isDone'] == true,
      taskType: json['taskType']?.toString() ?? 'Individu',
      reminderOffsetMinutes: (json['reminderOffsetMinutes'] as num?)?.toInt(),
      reminderMinutesBefore:
          (json['reminderMinutesBefore'] as num?)?.toInt() ??
          (json['reminderOffsetMinutes'] as num?)?.toInt(),
      notesOrLink: json['notesOrLink']?.toString(),
      subtasks:
          json['subtasks'] is List
              ? List<Subtask>.from(
                json['subtasks'].map((s) => Subtask.fromJson(s)),
              )
              : [],
      tags: json['tags'] is List ? List<String>.from(json['tags']) : [],
      recurrence:
          json['recurrence'] is Map
              ? Recurrence.fromJson(json['recurrence'])
              : Recurrence(),
      notes: json['notes']?.toString(),
      reminderAt:
          json['reminderAt'] != null
              ? DateTime.tryParse(json['reminderAt']?.toString() ?? '')
              : null,
    );
  }

  @override
  String toString() {
    return 'Task{id: $id, title: $title, deadline: $deadline, priority: $priority, category: $category, isDone: $isDone, valid: ${isValid()}}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Task && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  String get safeTitle => title.isEmpty ? 'No Title' : title;
  String get safeDescription =>
      description.isEmpty ? 'No Description' : description;
  String get safePriority => priority.isEmpty ? 'Sedang' : priority;
  String get safeCategory => category.isEmpty ? 'Lainnya' : category;
  String get safeId => id.isEmpty ? 'no-id' : id;

  String getFormattedDeadline() {
    try {
      final day = deadline.day.toString().padLeft(2, '0');
      final month = deadline.month.toString().padLeft(2, '0');
      final year = deadline.year.toString();
      return '$day/$month/$year';
    } catch (e) {
      return 'Invalid Date';
    }
  }
}
