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

    if (style == AppUiStyle.glassmorphism) {
      final baseColor =
          isDark
              ? scheme.surfaceContainerHighest.withValues(alpha: .58)
              : scheme.surface.withValues(alpha: .76);
      final suppliedColor = color;
      final tintedColor =
          suppliedColor == null
              ? baseColor
              : Color.alphaBlend(
                suppliedColor.withValues(alpha: .22),
                baseColor,
              );
      final gradientColors =
          isDark
              ? [
                Color.alphaBlend(
                  Colors.white.withValues(alpha: .12),
                  tintedColor,
                ),
                Color.alphaBlend(
                  Colors.white.withValues(alpha: .03),
                  tintedColor,
                ),
              ]
              : [
                Color.alphaBlend(
                  Colors.white.withValues(alpha: .72),
                  tintedColor,
                ),
                Color.alphaBlend(
                  Colors.white.withValues(alpha: .55),
                  tintedColor,
                ),
              ];
      return Container(
        margin: margin,
        decoration: BoxDecoration(
          borderRadius: shape,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? .28 : .08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: shape,
          clipBehavior: Clip.antiAlias,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradientColors,
                ),
                borderRadius: shape,
                border: Border.all(
                  color: Colors.white.withValues(alpha: isDark ? .22 : .65),
                  width: 1.1,
                ),
              ),
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      );
    }

    final decoration = switch (style) {
      AppUiStyle.minimalist => BoxDecoration(
        color: color ?? scheme.surfaceContainerLow,
        borderRadius: shape,
        border: Border.all(color: scheme.outlineVariant, width: 1),
      ),
      AppUiStyle.glassmorphism => const BoxDecoration(),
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
    return ThemedCard(
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      borderRadiusGeometry: borderRadiusGeometry,
      child: child,
    );
  }
}

class ThemedAlertDialog extends StatelessWidget {
  const ThemedAlertDialog({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.backgroundColor,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final screenHeight = MediaQuery.sizeOf(context).height;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ThemedCard(
        padding: EdgeInsets.zero,
        borderRadius: 24,
        color: backgroundColor,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: screenHeight * .82,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                  child: DefaultTextStyle.merge(
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    child: title!,
                  ),
                ),
              if (content != null)
                Flexible(
                  fit: FlexFit.loose,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                    child: DefaultTextStyle.merge(
                      style: textTheme.bodyMedium,
                      child: content!,
                    ),
                  ),
                ),
              if (actions != null && actions!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 4,
                    children: actions!,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
