import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppColorPalette {
  classicDefault,
  lagoon,
  emeraldMint,
  lavenderDusk,
}

enum AppUiStyle { minimalist, glassmorphism, softElevated }

class AppTheme {
  AppTheme._();

  static const _paletteKey = 'mindplan.color_palette.v1';
  static const _uiStyleKey = 'mindplan.ui_style.v1';

  static final colorPalette =
      ValueNotifier<AppColorPalette>(AppColorPalette.classicDefault);
  static final uiStyle = ValueNotifier<AppUiStyle>(AppUiStyle.minimalist);

  static Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    colorPalette.value = AppColorPalette.values.firstWhere(
      (value) => value.name == preferences.getString(_paletteKey),
      orElse: () => AppColorPalette.classicDefault,
    );
    uiStyle.value = AppUiStyle.values.firstWhere(
      (value) => value.name == preferences.getString(_uiStyleKey),
      orElse: () => AppUiStyle.minimalist,
    );
  }

  static Future<void> setColorPalette(AppColorPalette value) async {
    colorPalette.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_paletteKey, value.name);
  }

  static Future<void> setUiStyle(AppUiStyle value) async {
    uiStyle.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_uiStyleKey, value.name);
  }

  static ThemeData themeData(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final palette = colorPalette.value;
    final style = uiStyle.value;

    final Color accent;
    final Color? secondaryAccent;
    final Color? paletteContainer;
    final Color? secondaryContainerOverride;
    final Color? onSecondaryContainerOverride;
    switch (palette) {
      case AppColorPalette.classicDefault:
        accent = isDark ? const Color(0xFF6C91C2) : const Color(0xFF4A6FA5);
        secondaryAccent = null;
        paletteContainer = null;
        secondaryContainerOverride = null;
        onSecondaryContainerOverride = null;
        break;
      case AppColorPalette.lagoon:
        accent = const Color(0xFF0077B6);
        secondaryAccent = const Color(0xFF00B4D8);
        paletteContainer = const Color(0xFFCAF0F8);
        secondaryContainerOverride = null;
        onSecondaryContainerOverride = null;
        break;
      case AppColorPalette.emeraldMint:
        accent = const Color(0xFF059669);
        secondaryAccent = const Color(0xFF10B981);
        paletteContainer = const Color(0xFFD1FAE5);
        secondaryContainerOverride = null;
        onSecondaryContainerOverride = null;
        break;
      case AppColorPalette.lavenderDusk:
        accent =
            isDark ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9);
        secondaryAccent =
            isDark ? const Color(0xFFC4B5FD) : const Color(0xFF8B5CF6);
        paletteContainer = const Color(0xFFEDE9FE);
        secondaryContainerOverride =
            isDark
                ? const Color(0xFF6D28D9).withValues(alpha: .3)
                : const Color(0xFFEDE9FE);
        onSecondaryContainerOverride =
            isDark ? const Color(0xFFEDE9FE) : const Color(0xFF3B0764);
        break;
    }

    final pageBackground =
        isDark ? const Color(0xFF181A1F) : const Color(0xFFF4F5F7);
    final cardBackground =
        isDark ? const Color(0xFF21242B) : const Color(0xFFFCFCFD);
    final primaryText =
        isDark ? const Color(0xFFCFD5DF) : const Color(0xFF24292F);
    final secondaryText =
        isDark ? const Color(0xFF858E9C) : const Color(0xFF656D76);
    final borderColor =
        isDark ? const Color(0xFF2E333D) : const Color(0xFFE1E4E8);
    final inputBackground = cardBackground;
    final onAccent =
        palette == AppColorPalette.lavenderDusk && isDark
            ? const Color(0xFF1E1B4B)
            : Colors.white;

    final seededScheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    );
    final scheme = seededScheme.copyWith(
      primary: accent,
      secondary: secondaryAccent ?? seededScheme.secondary,
      secondaryContainer:
          secondaryContainerOverride ?? seededScheme.secondaryContainer,
      onSecondaryContainer:
          onSecondaryContainerOverride ?? seededScheme.onSecondaryContainer,
      primaryContainer:
          paletteContainer == null
              ? seededScheme.primaryContainer
              : isDark
              ? Color.lerp(paletteContainer, const Color(0xFF181A1F), .72)
              : paletteContainer,
      onPrimary: onAccent,
      surface: pageBackground,
      onSurface: primaryText,
      onSurfaceVariant: secondaryText,
      surfaceContainerLowest: cardBackground,
      surfaceContainerLow: cardBackground,
      surfaceContainer: cardBackground,
      surfaceContainerHighest: inputBackground,
      outline: borderColor,
      outlineVariant: borderColor,
    );

    final isMinimalist = style == AppUiStyle.minimalist;
    final isSoftElevated = style == AppUiStyle.softElevated;
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        style == AppUiStyle.glassmorphism ? 20 : 16,
      ),
      side:
          isSoftElevated
              ? BorderSide.none
              : BorderSide(
                color:
                    style == AppUiStyle.glassmorphism
                        ? scheme.primary.withValues(alpha: isDark ? .32 : .18)
                        : borderColor,
                width: 1,
              ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      scaffoldBackgroundColor: pageBackground,
      canvasColor: pageBackground,
      textTheme: ThemeData(
        brightness: brightness,
      ).textTheme.apply(bodyColor: primaryText, displayColor: primaryText),
      iconTheme: IconThemeData(color: secondaryText),
      appBarTheme: AppBarTheme(
        backgroundColor: pageBackground,
        foregroundColor: primaryText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: isSoftElevated ? 2 : 0,
        color:
            style == AppUiStyle.glassmorphism
                ? cardBackground.withValues(alpha: isDark ? .90 : .94)
                : cardBackground,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black.withValues(alpha: .08),
        shape: cardShape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor:
            style == AppUiStyle.glassmorphism
                ? (isDark
                    ? scheme.surfaceContainerHigh.withValues(alpha: .96)
                    : scheme.surface.withValues(alpha: .98))
                : scheme.surfaceContainerLow,
        surfaceTintColor:
            style == AppUiStyle.glassmorphism
                ? scheme.primary.withValues(alpha: .06)
                : Colors.transparent,
        elevation: 16,
        shadowColor: Colors.black.withValues(alpha: isDark ? .28 : .10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            style == AppUiStyle.glassmorphism ? 22 : 20,
          ),
          side: BorderSide(
            color:
                style == AppUiStyle.glassmorphism
                    ? Colors.white.withValues(alpha: isDark ? .22 : .65)
                    : scheme.outlineVariant,
            width: style == AppUiStyle.glassmorphism ? 1.1 : 1,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        indicatorColor: scheme.secondaryContainer,
        backgroundColor: cardBackground,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(color: secondaryText, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: accent,
          foregroundColor: onAccent,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: accent,
          foregroundColor: onAccent,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[
        AppThemeStyleExtension(
          style: style,
          isMinimalist: isMinimalist,
          isSoftElevated: isSoftElevated,
        ),
      ],
    );
  }

  static String paletteLabel(AppColorPalette value) => switch (value) {
    AppColorPalette.classicDefault => 'Classic Slate (Default)',
    AppColorPalette.lagoon => 'Lagoon',
    AppColorPalette.emeraldMint => 'Emerald Mint',
    AppColorPalette.lavenderDusk => 'Lavender Dusk',
  };

  static String uiStyleLabel(AppUiStyle value) => switch (value) {
    AppUiStyle.minimalist => 'Minimalis (Default)',
    AppUiStyle.glassmorphism => 'Glassmorphism',
    AppUiStyle.softElevated => 'Soft Elevated',
  };
}

class AppThemeStyleExtension extends ThemeExtension<AppThemeStyleExtension> {
  const AppThemeStyleExtension({
    required this.style,
    required this.isMinimalist,
    required this.isSoftElevated,
  });

  final AppUiStyle style;
  final bool isMinimalist;
  final bool isSoftElevated;

  @override
  AppThemeStyleExtension copyWith({
    AppUiStyle? style,
    bool? isMinimalist,
    bool? isSoftElevated,
  }) => AppThemeStyleExtension(
    style: style ?? this.style,
    isMinimalist: isMinimalist ?? this.isMinimalist,
    isSoftElevated: isSoftElevated ?? this.isSoftElevated,
  );

  @override
  AppThemeStyleExtension lerp(
    covariant AppThemeStyleExtension? other,
    double t,
  ) => this;
}
