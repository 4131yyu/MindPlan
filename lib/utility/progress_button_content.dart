import 'package:flutter/material.dart';

/// Keeps fast offline-first operations visible long enough to read their state.
Future<T> keepProgressVisible<T>(Future<T> operation) async {
  final results = await Future.wait<dynamic>([
    operation,
    Future<void>.delayed(const Duration(milliseconds: 650)),
  ]);
  return results.first as T;
}

class ProgressButtonContent extends StatefulWidget {
  const ProgressButtonContent({
    super.key,
    required this.isLoading,
    required this.label,
    required this.loadingLabel,
    this.isSuccess = false,
    this.successLabel = 'Berhasil',
    this.icon,
    this.labelStyle,
  });

  final bool isLoading;
  final bool isSuccess;
  final String label;
  final String loadingLabel;
  final String successLabel;
  final IconData? icon;
  final TextStyle? labelStyle;

  @override
  State<ProgressButtonContent> createState() => _ProgressButtonContentState();
}

class _ProgressButtonContentState extends State<ProgressButtonContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fillController;

  @override
  void initState() {
    super.initState();
    _fillController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _syncFill();
  }

  @override
  void didUpdateWidget(covariant ProgressButtonContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLoading != widget.isLoading ||
        oldWidget.isSuccess != widget.isSuccess) {
      _syncFill();
    }
  }

  void _syncFill() {
    if (widget.isSuccess) {
      _fillController.value = 1;
    } else if (widget.isLoading) {
      _fillController.forward(from: 0);
    } else {
      _fillController.value = 0;
    }
  }

  @override
  void dispose() {
    _fillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = widget.isSuccess
        ? widget.successLabel
        : widget.isLoading
        ? widget.loadingLabel
        : widget.label;
    final foreground = widget.isSuccess
        ? scheme.onTertiaryContainer
        : scheme.onPrimary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            ColoredBox(
              color: widget.isSuccess
                  ? scheme.tertiaryContainer
                  : widget.isLoading
                  ? scheme.primary.withValues(alpha: .82)
                  : scheme.primary,
            ),
            if (widget.isLoading && !widget.isSuccess)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _fillController,
                  builder: (context, _) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _fillController.value,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [scheme.primary, scheme.secondary],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: child,
                ),
                child: Row(
                  key: ValueKey((widget.isLoading, widget.isSuccess)),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.isSuccess)
                      Icon(
                        Icons.check_rounded,
                        size: 19,
                        color: foreground,
                      )
                    else if (!widget.isLoading && widget.icon != null)
                      Icon(widget.icon, size: 19, color: foreground),
                    if (widget.isSuccess ||
                        (!widget.isLoading && widget.icon != null))
                      const SizedBox(width: 8),
                    Text(
                      label,
                      style: (widget.labelStyle ?? const TextStyle()).copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
