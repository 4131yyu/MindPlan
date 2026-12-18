import 'package:flutter/material.dart';

class SquashToggle extends StatefulWidget {
  const SquashToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.activeColor,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;
  final Color? activeColor;

  @override
  State<SquashToggle> createState() => _SquashToggleState();
}

class _SquashToggleState extends State<SquashToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleX;
  late final Animation<double> _scaleY;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _scaleX = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1, end: .88), weight: 18),
      TweenSequenceItem(
        tween: Tween(begin: .88, end: 1.06)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 32,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.06, end: 1),
        weight: 50,
      ),
    ]).animate(_controller);
    _scaleY = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1, end: 1.08), weight: 18),
      TweenSequenceItem(
        tween: Tween(begin: 1.08, end: .96)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 32,
      ),
      TweenSequenceItem(tween: Tween(begin: .96, end: 1), weight: 50),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant SquashToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _playSquash();
  }

  void _playSquash() => _controller.forward(from: 0);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = widget.activeColor ?? scheme.primary;
    final enabled = widget.onChanged != null;
    final inactiveTrack = scheme.surfaceContainerHighest;
    final thumbColor = widget.value ? scheme.onPrimary : scheme.surface;

    return Semantics(
      label: widget.semanticLabel,
      toggled: widget.value,
      enabled: enabled,
      button: true,
      child: Tooltip(
        message: widget.semanticLabel ?? 'Sakelar',
        child: InkResponse(
          onTap:
              enabled
                  ? () {
                    _playSquash();
                    widget.onChanged!(!widget.value);
                  }
                  : null,
          radius: 26,
          containedInkWell: true,
          child: SizedBox(
            width: 56,
            height: 44,
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) => Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(
                    _scaleX.value,
                    _scaleY.value,
                    1,
                  ),
                  child: child,
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  width: 48,
                  height: 28,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: widget.value ? active : inactiveTrack,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color:
                          widget.value
                              ? active
                              : scheme.outlineVariant.withValues(
                                alpha: enabled ? 1 : .55,
                              ),
                    ),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    alignment:
                        widget.value
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: thumbColor,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 140),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(scale: animation, child: child),
                        ),
                        child: widget.value
                            ? Icon(
                                Icons.check_rounded,
                                key: const ValueKey('checked'),
                                size: 14,
                                color: active,
                              )
                            : const SizedBox(
                                key: ValueKey('unchecked'),
                                width: 14,
                                height: 14,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
