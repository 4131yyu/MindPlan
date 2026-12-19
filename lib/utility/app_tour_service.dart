import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

export 'package:tutorial_coach_mark/tutorial_coach_mark.dart' show ContentAlign;

class AppTourStep {
  const AppTourStep({
    required this.id,
    required this.key,
    required this.title,
    required this.description,
    this.alignment = ContentAlign.bottom,
  });

  final String id;
  final GlobalKey key;
  final String title;
  final String description;
  final ContentAlign alignment;
}

class AppTourService {
  AppTourService._();

  static const home = 'tour_seen_home';
  static const tasks = 'tour_seen_tasks';
  static const stats = 'tour_seen_stats';
  static const addTask = 'tour_seen_add_task';
  static const schedule = 'tour_seen_schedule';
  static const taskCardGesture = 'tour_seen_task_card_gesture';
  static const _tourFlags = [home, tasks, stats, addTask, schedule, taskCardGesture];

  static bool _isShowing = false;
  static bool _isStarting = false;
  static final ValueNotifier<int> activityRevision = ValueNotifier<int>(0);

  static bool get isShowing => _isShowing || _isStarting;

  static void _setShowing(bool showing) {
    _isShowing = showing;
    activityRevision.value++;
  }

  static void _setStarting(bool starting) {
    _isStarting = starting;
    activityRevision.value++;
  }

  static Future<void> startIfNeeded({
    required BuildContext context,
    required String page,
    required List<AppTourStep> steps,
    Future<void> Function(AppTourStep step)? beforeFocus,
  }) async {
    if (_isShowing || _isStarting || steps.isEmpty || !context.mounted) return;
    _setStarting(true);
    late final SharedPreferences preferences;
    try {
      preferences = await SharedPreferences.getInstance();
    } catch (error) {
      _setStarting(false);
      debugPrint('Status panduan aplikasi gagal dimuat: $error');
      return;
    }
    if (preferences.getBool(page) ?? false) {
      _setStarting(false);
      return;
    }
    final uniqueKeys = steps.map((step) => step.key).toSet();
    if (!context.mounted ||
        steps.first.key.currentContext == null ||
        uniqueKeys.length != steps.length) {
      _setStarting(false);
      return;
    }

    _setStarting(false);
    _setShowing(true);
    late final TutorialCoachMark tour;
    final targetSteps = <TargetFocus>[];
    for (var index = 0; index < steps.length; index++) {
      final step = steps[index];
      targetSteps.add(
        TargetFocus(
          identify: step.id,
          keyTarget: step.key,
          shape: ShapeLightFocus.RRect,
          radius: 16,
          paddingFocus: 8,
          enableTargetTab: false,
          enableOverlayTab: false,
          contents: [
            TargetContent(
              align: ContentAlign.custom,
              padding: EdgeInsets.zero,
              customPosition: CustomTargetContentPosition(
                top: 16,
                left: 16,
                right: 16,
              ),
              child: _AppTourTooltip(
                title: step.title,
                description: step.description,
                stepLabel: '${index + 1}/${steps.length}',
                isLast: index == steps.length - 1,
                onSkip: () => tour.skip(),
                onContinue: () {
                  if (index == steps.length - 1) {
                    tour.finish();
                  } else {
                    tour.next();
                  }
                },
              ),
            ),
          ],
        ),
      );
    }

    tour = TutorialCoachMark(
      targets: targetSteps,
      colorShadow: Colors.black,
      opacityShadow: .62,
      pulseEnable: true,
      hideSkip: true,
      disableBackButton: true,
      focusAnimationDuration: const Duration(milliseconds: 260),
      unFocusAnimationDuration: const Duration(milliseconds: 220),
      beforeFocus: (target) async {
        final step = steps.cast<AppTourStep?>().firstWhere(
          (candidate) => candidate?.id == target.identify,
          orElse: () => null,
        );
        if (step == null) return;
        await beforeFocus?.call(step);
        if (!context.mounted) return;

        final targetContext = target.keyTarget?.currentContext;
        final renderObject = targetContext?.findRenderObject();
        if (renderObject is! RenderBox || !renderObject.hasSize) return;

        final screenSize = MediaQuery.sizeOf(context);
        final safePadding = MediaQuery.paddingOf(context);
        final viewInsets = MediaQuery.viewInsetsOf(context);
        const edgeMargin = 16.0;
        const targetGap = 12.0;
        const desiredTooltipHeight = 224.0;
        final safeTop = math.max(safePadding.top, viewInsets.top) + edgeMargin;
        final safeBottom =
            screenSize.height -
            math.max(safePadding.bottom, viewInsets.bottom) -
            edgeMargin;
        final targetTop = renderObject.localToGlobal(Offset.zero).dy;
        final targetBottom = targetTop + renderObject.size.height;
        final haloHeight = renderObject.size.height * .6 + 8;
        final aboveBottom = targetTop - haloHeight - targetGap;
        final belowTop = targetBottom + haloHeight + targetGap;
        final aboveSpace = math.max(0.0, aboveBottom - safeTop);
        final belowSpace = math.max(0.0, safeBottom - belowTop);
        final preferAbove = step.alignment == ContentAlign.top;

        var placeAbove =
            preferAbove && aboveSpace >= desiredTooltipHeight ||
            belowSpace < desiredTooltipHeight && aboveSpace > belowSpace;
        var slotTop = placeAbove ? safeTop : belowTop;
        var slotBottom = placeAbove ? aboveBottom : safeBottom;
        slotTop = slotTop.clamp(safeTop, safeBottom).toDouble();
        slotBottom = slotBottom.clamp(slotTop, safeBottom).toDouble();

        if (slotBottom - slotTop < desiredTooltipHeight) {
          // When neither side can fit the card, use the whole safe viewport.
          slotTop = safeTop;
          slotBottom = safeBottom;
          placeAbove = targetTop > screenSize.height / 2;
        }

        final content = target.contents?.firstOrNull;
        if (content == null) return;
        target.contents!
          ..clear()
          ..add(
            TargetContent(
              align: ContentAlign.custom,
              padding: EdgeInsets.zero,
              customPosition: CustomTargetContentPosition(
                top: slotTop,
                bottom: screenSize.height - slotBottom,
                left: edgeMargin,
                right: edgeMargin,
              ),
              child: _TourTooltipPlacement(
                placeAbove: placeAbove,
                child: content.child!,
              ),
            ),
          );
      },
      onFinish: () {
        _saveSeenFlag(preferences, page);
        _setShowing(false);
      },
      onSkip: () {
        _saveSeenFlag(preferences, page);
        _setShowing(false);
        return true;
      },
    );
    try {
      tour.show(context: context, rootOverlay: true);
    } catch (error) {
      _setShowing(false);
      debugPrint('Panduan aplikasi gagal ditampilkan: $error');
    }
  }

  static void _saveSeenFlag(SharedPreferences preferences, String page) {
    unawaited(
      preferences.setBool(page, true).then<void>((_) {}).catchError((
        Object error,
      ) {
        debugPrint('Status panduan gagal disimpan: $error');
      }),
    );
  }

  static Future<void> resetAll() async {
    final preferences = await SharedPreferences.getInstance();
    for (final flag in _tourFlags) {
      await preferences.remove(flag);
    }
  }
}

class _AppTourTooltip extends StatelessWidget {
  const _AppTourTooltip({
    required this.title,
    required this.description,
    required this.stepLabel,
    required this.isLast,
    required this.onSkip,
    required this.onContinue,
  });

  final String title;
  final String description;
  final String stepLabel;
  final bool isLast;
  final VoidCallback onSkip;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxHeight = math.max(
          0.0,
          constraints.hasBoundedHeight
              ? constraints.maxHeight
              : MediaQuery.sizeOf(context).height -
                    MediaQuery.paddingOf(context).vertical -
                    MediaQuery.viewInsetsOf(context).vertical -
                    32,
        );
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 340, maxHeight: maxHeight),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: .6),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .14),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    fit: FlexFit.loose,
                    child: SingleChildScrollView(
                      child: Text(
                        description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        stepLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      TextButton(onPressed: onSkip, child: const Text('Lewati')),
                      const SizedBox(width: 6),
                      FilledButton(
                        onPressed: onContinue,
                        child: Text(isLast ? 'Mengerti' : 'Lanjut'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TourTooltipPlacement extends StatelessWidget {
  const _TourTooltipPlacement({required this.placeAbove, required this.child});

  final bool placeAbove;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Align(
      alignment: placeAbove ? Alignment.bottomCenter : Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: constraints.maxHeight),
        child: child,
      ),
    ),
  );
}
