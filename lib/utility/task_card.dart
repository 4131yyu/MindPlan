import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'task_model.dart';
import 'themed_surface.dart';
import 'linkable_task_text.dart';
import 'deadline_remaining_text.dart';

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
  bool _isPressed = false;
  late AnimationController _animationController;
  late Animation<double> _dragAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 240),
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
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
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
    final attachmentBytes = _firstAttachmentBytes(currentTask);

    // Adaptive background for light/dark mode
    final background = _getBackgroundColor(currentTask, colorScheme);

    // Adaptive priority color for dark mode
    final priorityColor = _getPriorityColor(currentTask, colorScheme);

    final dragThreshold = 80.0;
    final actionWidth = 100.0;

    return GestureDetector(
      onHorizontalDragStart:
          widget.enableSwipe
              ? (_) {
                if (_animationController.isAnimating) {
                  _animationController.stop();
                }
              }
              : null,
      onHorizontalDragUpdate:
          widget.enableSwipe
              ? (details) {
                if (_animationController.isAnimating) return;
                setState(() {
                  _dragOffset += details.delta.dx;
                  _dragOffset = _dragOffset.clamp(-actionWidth, actionWidth);
                });
              }
              : null,
      onHorizontalDragEnd:
          widget.enableSwipe
              ? (details) {
                if (_dragOffset > dragThreshold) {
                  widget.onSwipeRight?.call();
                  _animateTo(0);
                } else if (_dragOffset < -dragThreshold) {
                  widget.onSwipeLeft?.call();
                  _animateTo(0);
                } else {
                  _animateTo(0);
                }
              }
              : null,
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
                                    color: _getActionIconColor(
                                      colorScheme,
                                      true,
                                    ),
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
                  child: ThemedCard(
                    color: background,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: widget.onTap,
                        onHighlightChanged: (pressed) {
                          if (_isPressed != pressed) {
                            setState(() => _isPressed = pressed);
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedScale(
                          scale: _isPressed ? .992 : 1,
                          duration: const Duration(milliseconds: 110),
                          curve: Curves.easeOut,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (attachmentBytes != null) ...[
                                    SizedBox(
                                      width: 56,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.memory(
                                          attachmentBytes,
                                          cacheWidth: 112,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (_, _, _) =>
                                                  const SizedBox.shrink(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                  Container(
                                    width: 4,
                                    decoration: BoxDecoration(
                                      color: priorityColor,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: AnimatedOpacity(
                                      opacity: currentTask.isDone ? .82 : 1,
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          LinkableTaskText(
                                            currentTask.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(
                                              context,
                                            ).textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              decoration:
                                                  currentTask.isDone
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null,
                                              color: colorScheme.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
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
                                          const SizedBox(height: 6),
                                          DeadlineRemainingText(
                                            deadline: currentTask.deadline,
                                            isCompleted: currentTask.isDone,
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodySmall?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (currentTask
                                              .subtasks
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            _SubtasksPreview(
                                              task: currentTask,
                                              colorScheme: colorScheme,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Right side - task completion toggle
                                  const SizedBox(width: 12),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      IconButton(
                                        tooltip:
                                            currentTask.isDone
                                                ? 'Tandai belum selesai'
                                                : 'Tandai selesai',
                                        onPressed:
                                            widget.onToggle == null
                                                ? null
                                                : () => widget.onToggle!(
                                                  !currentTask.isDone,
                                                ),
                                        icon: Icon(
                                          currentTask.isDone
                                              ? Icons.check_circle
                                              : Icons.radio_button_unchecked,
                                          color:
                                              currentTask.isDone
                                                  ? colorScheme.secondary
                                                  : colorScheme.onSurfaceVariant,
                                          size: 24,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 40,
                                          minHeight: 40,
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
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Color? _getBackgroundColor(Task task, ColorScheme colorScheme) {
    if (task.isDone) {
      return colorScheme.secondaryContainer.withValues(alpha: .24);
    }
    if (task.isOverdue()) {
      return colorScheme.errorContainer.withValues(alpha: .24);
    }
    return null;
  }

  Color _getPriorityColor(Task task, ColorScheme colorScheme) {
    return switch (task.priority) {
      'Tinggi' => colorScheme.error,
      'Sedang' => colorScheme.secondary,
      'Rendah' => colorScheme.primary,
      _ => colorScheme.onSurfaceVariant,
    };
  }

  Color _getActionBackgroundColor(ColorScheme colorScheme, bool isRightSwipe) {
    if (isRightSwipe) {
      return colorScheme.secondaryContainer.withValues(alpha: .55);
    } else {
      return colorScheme.errorContainer.withValues(alpha: .55);
    }
  }

  Color _getActionBorderColor(ColorScheme colorScheme, bool isRightSwipe) {
    if (isRightSwipe) {
      return colorScheme.secondary;
    } else {
      return colorScheme.error;
    }
  }

  Color _getActionIconColor(ColorScheme colorScheme, bool isRightSwipe) {
    if (isRightSwipe) {
      return colorScheme.onSecondaryContainer;
    } else {
      return colorScheme.onErrorContainer;
    }
  }

  Uint8List? _firstAttachmentBytes(Task task) {
    final value =
        task.imageBase64List.isNotEmpty
            ? task.imageBase64List.first
            : task.imageBase64;
    if (value == null || value.isEmpty) return null;
    try {
      final encoded = value.contains(',') ? value.split(',').last : value;
      return base64Decode(encoded);
    } catch (_) {
      return null;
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
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * .62,
      ),
      child: Container(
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
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: foreground),
              ),
            ),
          ],
        ),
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
      ],
    );
  }
}
