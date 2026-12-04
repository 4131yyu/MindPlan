import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

import 'task_model.dart';

class TaskCard extends StatefulWidget {
  final Task? task;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onSwipeRight; // Swipe right to toggle done
  final VoidCallback? onSwipeLeft; // Swipe left to delete
  final bool enableSwipe;

  const TaskCard({
    super.key,
    required this.task,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onToggle,
    this.onSwipeRight,
    this.onSwipeLeft,
    this.enableSwipe = true,
  });

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard>
    with SingleTickerProviderStateMixin {
  double _dragOffset = 0;
  late AnimationController _animationController;
  late Animation<double> _dragAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 180),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    if (_animationController.isAnimating) {
      _animationController.stop();
    }
    _dragAnimation = Tween<double>(begin: _dragOffset, end: target).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward(from: 0).then((_) {
      if (mounted) {
        setState(() {
          _dragOffset = target;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentTask = widget.task;
    if (currentTask == null || !currentTask.isValid()) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final color = _priorityColor(currentTask.priority);
    final isOverdue = currentTask.isOverdue();

    // Adaptive background for light/dark mode
    final background = _getBackgroundColor(currentTask, colorScheme);

    // Adaptive priority color for dark mode
    final priorityColor = _getPriorityColor(currentTask, colorScheme);

    final dragThreshold = 80.0;
    final actionWidth = 100.0;

    return GestureDetector(
      onHorizontalDragStart: widget.enableSwipe ? (_) {
        if (_animationController.isAnimating) {
          _animationController.stop();
        }
      } : null,
      onHorizontalDragUpdate: widget.enableSwipe ? (details) {
        if (_animationController.isAnimating) return;
        setState(() {
          _dragOffset += details.delta.dx;
          _dragOffset = _dragOffset.clamp(-actionWidth, actionWidth);
        });
      } : null,
      onHorizontalDragEnd: widget.enableSwipe ? (details) {
        if (_dragOffset > dragThreshold) {
          widget.onSwipeRight?.call();
          _animateTo(0);
        } else if (_dragOffset < -dragThreshold) {
          widget.onSwipeLeft?.call();
          _animateTo(0);
        } else {
          _animateTo(0);
        }
      } : null,
      child: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          final effectiveOffset =
              _animationController.isAnimating
                  ? _dragAnimation.value
                  : _dragOffset;

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Background action layer - shows during swipe
                Positioned.fill(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    curve: Curves.easeOut,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color:
                          effectiveOffset > 30
                              ? _getActionBackgroundColor(colorScheme, true)
                              : effectiveOffset < -30
                              ? _getActionBackgroundColor(colorScheme, false)
                              : Colors.transparent,
                      border: Border.all(
                        color:
                            effectiveOffset > 30
                                ? _getActionBorderColor(colorScheme, true)
                                : effectiveOffset < -30
                                ? _getActionBorderColor(colorScheme, false)
                                : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Left action (swipe right -> done)
                        if (effectiveOffset > 40)
                          Expanded(
                            child: Container(
                              // height: 60,
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.only(left: 20),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: _getActionIconColor(colorScheme, true),
                                    size: 32,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Selesai',
                                    style: TextStyle(
                                      color: _getActionIconColor(
                                        colorScheme,
                                        true,
                                      ),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // Right action (swipe left -> delete)
                        if (effectiveOffset < -40)
                          Expanded(
                            child: Container(
                              // height: 60,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Icon(
                                    Icons.delete_outline,
                                    color: _getActionIconColor(
                                      colorScheme,
                                      false,
                                    ),
                                    size: 32,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Hapus',
                                    style: TextStyle(
                                      color: _getActionIconColor(
                                        colorScheme,
                                        false,
                                      ),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                // Main card - slides on top
                Transform.translate(
                  offset: Offset(effectiveOffset, 0),
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: background,
                      border: Border.all(
                        color: color.withValues(alpha: 0.55),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.3 : 0.05,
                          ),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Card(
                      margin: EdgeInsets.zero,
                      color: Colors.transparent,
                      elevation: 0,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: InkWell(
                        onTap: widget.onTap,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (currentTask.imageBase64List.isNotEmpty ||
                                  currentTask.imageBase64 != null) ...[
                                _TaskImagePreview(
                                  encodedImage:
                                      currentTask.imageBase64List.isNotEmpty
                                          ? currentTask.imageBase64List.first
                                          : currentTask.imageBase64!,
                                ),
                                const SizedBox(width: 12),
                              ],
                              Container(
                                width: 4,
                                height: 72,
                                margin: const EdgeInsets.only(top: 2),
                                decoration: BoxDecoration(
                                  color: priorityColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      currentTask.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        decoration:
                                            currentTask.isDone
                                                ? TextDecoration.lineThrough
                                                : null,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    SizedBox(
                                      height: 28,
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          children: [
                                            _MetaChip(
                                              colorScheme: colorScheme,
                                              icon: Icons.schedule_outlined,
                                              label: DateFormat(
                                                'EEE, dd MMM · HH:mm',
                                                'id_ID',
                                              ).format(currentTask.deadline),
                                            ),
                                            _MetaChip(
                                              colorScheme: colorScheme,
                                              icon: Icons.flag_outlined,
                                              label: currentTask.priority,
                                              color: priorityColor,
                                            ),
                                            if (currentTask.category !=
                                                'Lainnya')
                                              _MetaChip(
                                                colorScheme: colorScheme,
                                                icon: Icons.school_outlined,
                                                label: currentTask.category,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _statusLabel(currentTask),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall?.copyWith(
                                        color:
                                            isOverdue
                                                ? _getOverdueColor(colorScheme)
                                                : colorScheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    // Subtasks preview
                                    if (currentTask.subtasks.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      _SubtasksPreview(
                                        task: currentTask,
                                        colorScheme: colorScheme,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              // Right side - only toggle indicator (non-interactive)
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Toggle indicator (non-interactive, just visual)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Icon(
                                      currentTask.isDone
                                          ? Icons.check_circle
                                          : Icons.radio_button_unchecked,
                                      color:
                                          currentTask.isDone
                                              ? Colors.green
                                              : Colors.grey,
                                      size: 24,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Color _getBackgroundColor(Task task, ColorScheme colorScheme) {
    final isDark = colorScheme.brightness == Brightness.dark;
    if (task.isDone) {
      return isDark
          ? Colors.green.shade900.withValues(alpha: 0.3)
          : Colors.green.shade50;
    }
    if (task.isOverdue()) {
      return isDark
          ? Colors.red.shade900.withValues(alpha: 0.3)
          : Colors.red.shade50;
    }
    return colorScheme.surfaceContainerLow;
  }

  Color _getPriorityColor(Task task, ColorScheme colorScheme) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final baseColor = switch (task.priority) {
      'Tinggi' => Colors.red,
      'Sedang' => Colors.orange,
      'Rendah' => Colors.green,
      _ => Colors.grey,
    };
    return isDark ? baseColor.shade300 : baseColor.shade600;
  }

  Color _getActionBackgroundColor(ColorScheme colorScheme, bool isRightSwipe) {
    final isDark = colorScheme.brightness == Brightness.dark;
    if (isRightSwipe) {
      return isDark
          ? Colors.green.shade900.withValues(alpha: 0.4)
          : Colors.green.shade100;
    } else {
      return isDark
          ? Colors.red.shade900.withValues(alpha: 0.4)
          : Colors.red.shade100;
    }
  }

  Color _getActionBorderColor(ColorScheme colorScheme, bool isRightSwipe) {
    final isDark = colorScheme.brightness == Brightness.dark;
    if (isRightSwipe) {
      return isDark ? Colors.green.shade300 : Colors.green.shade300;
    } else {
      return isDark ? Colors.red.shade300 : Colors.red.shade300;
    }
  }

  Color _getActionIconColor(ColorScheme colorScheme, bool isRightSwipe) {
    final isDark = colorScheme.brightness == Brightness.dark;
    if (isRightSwipe) {
      return isDark ? Colors.green.shade300 : Colors.green.shade700;
    } else {
      return isDark ? Colors.red.shade300 : Colors.red.shade700;
    }
  }

  Color _getOverdueColor(ColorScheme colorScheme) {
    final isDark = colorScheme.brightness == Brightness.dark;
    return isDark ? Colors.red.shade300 : Colors.red.shade700;
  }

  Color _priorityColor(String priority) {
    return switch (priority) {
      'Tinggi' => Colors.red,
      'Sedang' => Colors.orange,
      'Rendah' => Colors.green,
      _ => Colors.grey,
    };
  }

  String _statusLabel(Task currentTask) {
    if (currentTask.isDone) return 'Selesai';
    if (currentTask.isOverdue()) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final dueDate = DateTime(
        currentTask.deadline.year,
        currentTask.deadline.month,
        currentTask.deadline.day,
      );
      final lateDays = today.difference(dueDate).inDays;
      return lateDays <= 0
          ? 'Terlambat'
          : lateDays == 1
          ? 'Terlambat • 1 hari'
          : 'Terlambat • $lateDays hari';
    }
    return currentTask.getRelativeDays();
  }
}

class _TaskImagePreview extends StatelessWidget {
  final String encodedImage;

  const _TaskImagePreview({required this.encodedImage});

  @override
  Widget build(BuildContext context) {
    try {
      final imageBytes = base64Decode(encodedImage);
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          imageBytes,
          width: 56,
          height: 72,
          fit: BoxFit.cover,
        ),
      );
    } on FormatException {
      return const SizedBox.shrink();
    }
  }
}

class _MetaChip extends StatelessWidget {
  final ColorScheme colorScheme;
  final IconData icon;
  final String label;
  final Color? color;

  const _MetaChip({
    required this.colorScheme,
    required this.icon,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? colorScheme.onSurfaceVariant;
    final isDark = colorScheme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, color: foreground)),
        ],
      ),
    );
  }
}

class _SubtasksPreview extends StatelessWidget {
  final Task task;
  final ColorScheme colorScheme;

  const _SubtasksPreview({required this.task, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final doneCount = task.completedSubtasksCount;
    final totalCount = task.totalSubtasksCount;
    final progress = task.subtaskProgress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.checklist,
              size: 12,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              'Subtugas: $doneCount/$totalCount',
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Text(
              '${(task.subtaskProgress * 100).round()}%',
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children:
              task.subtasks.take(3).map((subtask) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color:
                        subtask.isDone
                            ? colorScheme.primary.withValues(alpha: 0.15)
                            : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          subtask.isDone
                              ? colorScheme.primary.withValues(alpha: 0.3)
                              : colorScheme.outlineVariant,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        subtask.isDone
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 12,
                        color:
                            subtask.isDone
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        subtask.title,
                        style: TextStyle(
                          fontSize: 10,
                          color:
                              subtask.isDone
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              }).toList(),
        ),
        if (task.subtasks.length > 3)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '+${task.subtasks.length - 3} subtugas lainnya...',
              style: TextStyle(
                fontSize: 10,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
