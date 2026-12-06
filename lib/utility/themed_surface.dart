import 'package:flutter/material.dart';
import 'dart:ui' as ui;

import 'app_theme.dart';

class ThemedScaffoldBackground extends StatelessWidget {
  const ThemedScaffoldBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = AppTheme.uiStyle.value;
    if (style != AppUiStyle.glassmorphism) {
      return ColoredBox(color: scheme.surface, child: child);
    }

    final isDark = scheme.brightness == Brightness.dark;
    final palette = AppTheme.colorPalette.value;
    final List<Color> gradientColors;
    if (palette == AppColorPalette.classicDefault) {
      gradientColors =
          isDark
              ? const [
                  Color(0xFF162032),
                  Color(0xFF111A2A),
                  Color(0xFF080C14),
                ]
              : [
                  Color.lerp(scheme.surface, scheme.primaryContainer, .45)!,
                  scheme.surface,
                ];
    } else if (palette == AppColorPalette.lagoon) {
      gradientColors =
          isDark
              ? const [
                Color(0xFF03045E),
                Color(0xFF09264A),
                Color(0xFF060B16),
              ]
              : const [Color(0xFFE0F7FA), Color(0xFFF8FAFC)];
    } else if (palette == AppColorPalette.emeraldMint) {
      gradientColors =
          isDark
              ? const [
                Color(0xFF042F24),
                Color(0xFF0B2019),
                Color(0xFF060D0B),
              ]
              : const [Color(0xFFECFDF5), Color(0xFFF8FAFC)];
    } else {
      gradientColors =
          isDark
              ? const [
                Color(0xFF231147),
                Color(0xFF150D28),
                Color(0xFF090614),
              ]
              : const [Color(0xFFF5F3FF), Color(0xFFFAF9FF)];
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
      ),
      child: child,
    );
  }
}

class ThemedCard extends StatelessWidget {
  const ThemedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius,
    this.borderRadiusGeometry,
    this.color,
    this.clipBehavior = Clip.none,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final BorderRadiusGeometry? borderRadiusGeometry;
  final Color? color;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = AppTheme.uiStyle.value;
    final radius = borderRadius ?? (style == AppUiStyle.glassmorphism ? 20.0 : 16.0);
    final shape = borderRadiusGeometry ?? BorderRadius.circular(radius);
    final isDark = scheme.brightness == Brightness.dark;

    final decoration = switch (style) {
      AppUiStyle.minimalist => BoxDecoration(
        color: color ?? scheme.surfaceContainerLow,
        borderRadius: shape,
        border: Border.all(color: scheme.outlineVariant, width: 1),
      ),
      AppUiStyle.glassmorphism => BoxDecoration(
        color:
            isDark
                ? (color?.withValues(alpha: .12) ??
                    Colors.white.withValues(alpha: .07))
                : (color ?? scheme.surfaceContainerLow.withValues(alpha: .72)),
        borderRadius: shape,
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withValues(alpha: .16)
                  : scheme.primary.withValues(alpha: .22),
          width: 1,
        ),
      ),
      AppUiStyle.softElevated => BoxDecoration(
        color: color ?? scheme.surfaceContainerLow,
        borderRadius: shape,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .20 : .07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
    };

    return Container(
      margin: margin,
      clipBehavior: clipBehavior,
      decoration: decoration,
      padding: padding,
      child: child,
    );
  }
}

/// A themed surface for a small number of static, floating UI elements.
/// Glass blur should not be used for repeated items in scrolling lists.
class ThemedFloatingSurface extends StatelessWidget {
  const ThemedFloatingSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.margin,
    this.borderRadius = 20,
    this.borderRadiusGeometry,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final BorderRadiusGeometry? borderRadiusGeometry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (AppTheme.uiStyle.value != AppUiStyle.glassmorphism) {
      return ThemedCard(
        padding: padding,
        margin: margin,
        borderRadius: borderRadius,
        borderRadiusGeometry: borderRadiusGeometry,
        child: child,
      );
    }

    final isDark = scheme.brightness == Brightness.dark;
    final shape =
        borderRadiusGeometry ?? BorderRadius.circular(borderRadius);
    return Container(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(
          color:
              isDark
                  ? Colors.white.withValues(alpha: .16)
                  : scheme.primary.withValues(alpha: .22),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color:
                  isDark
                      ? Colors.white.withValues(alpha: .07)
                      : scheme.surface.withValues(alpha: .72),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
