import 'dart:async';

import 'package:flutter/material.dart';

class DeadlineRemainingText extends StatefulWidget {
  const DeadlineRemainingText({
    super.key,
    required this.deadline,
    required this.isCompleted,
    this.style,
  });

  final DateTime deadline;
  final bool isCompleted;
  final TextStyle? style;

  @override
  State<DeadlineRemainingText> createState() => _DeadlineRemainingTextState();
}

class _DeadlineRemainingTextState extends State<DeadlineRemainingText> {
  @override
  void initState() {
    super.initState();
    _DeadlineClock.instance.start();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DateTime>(
      valueListenable: _DeadlineClock.instance.now,
      builder: (context, now, _) {
        final result = _formatDeadlineRemaining(
          deadline: widget.deadline,
          isCompleted: widget.isCompleted,
          now: now,
        );
        final scheme = Theme.of(context).colorScheme;
        final color = switch (result.kind) {
          _DeadlineKind.warning => scheme.tertiary,
          _DeadlineKind.overdue => scheme.error,
          _DeadlineKind.completed => scheme.secondary,
          _DeadlineKind.normal => scheme.onSurfaceVariant,
        };
        return Text(
          result.text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: widget.style?.copyWith(color: color) ??
              Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
        );
      },
    );
  }
}

enum _DeadlineKind { normal, warning, overdue, completed }

({String text, _DeadlineKind kind}) _formatDeadlineRemaining({
  required DateTime deadline,
  required bool isCompleted,
  required DateTime now,
}) {
  if (isCompleted) return (text: 'Selesai', kind: _DeadlineKind.completed);
  if (now.isAfter(deadline)) {
    final late = now.difference(deadline);
    if (late.inDays >= 1) {
      return (text: 'Terlambat ${late.inDays} hari', kind: _DeadlineKind.overdue);
    }
    if (late.inHours >= 1) {
      return (text: 'Terlambat ${late.inHours} jam', kind: _DeadlineKind.overdue);
    }
    if (late.inMinutes >= 1) {
      return (text: 'Terlambat ${late.inMinutes} menit', kind: _DeadlineKind.overdue);
    }
    return (text: 'Terlambat < 1 menit', kind: _DeadlineKind.overdue);
  }

  final left = deadline.difference(now);
  if (left.inDays >= 1) {
    final hours = left.inHours % 24;
    return (
      text: hours == 0
          ? '${left.inDays} hari lagi'
          : '${left.inDays} hari $hours jam lagi',
      kind: _DeadlineKind.normal,
    );
  }
  if (left.inHours >= 1) {
    final minutes = left.inMinutes % 60;
    return (
      text: minutes == 0
          ? '${left.inHours} jam lagi'
          : '${left.inHours} jam $minutes menit lagi',
      kind: _DeadlineKind.normal,
    );
  }
  if (left.inMinutes >= 2) {
    return (text: '${left.inMinutes} menit lagi', kind: _DeadlineKind.normal);
  }
  return (text: 'Beberapa saat lagi', kind: _DeadlineKind.warning);
}

class _DeadlineClock with WidgetsBindingObserver {
  _DeadlineClock._();

  static final instance = _DeadlineClock._();
  final ValueNotifier<DateTime> now = ValueNotifier(DateTime.now());
  Timer? _timer;
  bool _observing = false;

  void start() {
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.inactive ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.detached) {
      return;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 30), (_) => _tick());
  }

  void _tick() => now.value = DateTime.now();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tick();
      start();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }
}
