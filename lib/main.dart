import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'Pages/main_page.dart';
import 'Pages/splash_screen.dart';
import 'utility/task_data.dart';
import 'utility/category_data.dart';
import 'utility/app_settings.dart';
import 'Pages/login_screen.dart';
import 'Pages/register_screen.dart';
import 'Pages/profile_page.dart';
import 'utility/user_data.dart';
import 'utility/user_session.dart';
import 'utility/reminder_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'Pages/email_verification_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);

  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }

  await initializeDateFormatting('id_ID', null);
  await initializeTaskStorage();
  await initializeCategoryStorage();
  await initializeUserStorage();
  await UserSession.instance.restore();
  await bindCurrentUserTaskSync();
  await bindCurrentUserCategorySync();
  await AppSettings.initialize();
  await ReminderService.instance.init();

  runApp(const ProjectApp());
}

class ProjectApp extends StatelessWidget {
  const ProjectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(412, 917),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: AppSettings.themeMode,
          builder:
              (context, mode, _) => MaterialApp(
                home: const SplashScreen(),
                themeMode: mode,
                theme: _theme(Brightness.light),
                darkTheme: _theme(Brightness.dark),
                debugShowCheckedModeBanner: false,
                title: 'MindPlan',
                routes: {
                  '/home': (context) => const MainPage(),
                  '/login': (context) => const LoginScreen(),
                  '/register': (context) => const RegisterScreen(),
                  '/verify-email': (context) => const EmailVerificationPage(),
                  '/profile': (context) => const ProfilePage(),
                },
              ),
        );
      },
    );
  }
}

ThemeData _theme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final accent = isDark ? const Color(0xFF6C91C2) : const Color(0xFF4A6FA5);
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
  final inputBackground =
      isDark ? const Color(0xFF21242B) : const Color(0xFFFCFCFD);
  final onAccent = isDark ? const Color(0xFF181A1F) : const Color(0xFFFCFCFD);
  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
  ).copyWith(
    primary: accent,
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
      elevation: 0,
      color: cardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: 1),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        backgroundColor: accent,
        foregroundColor: onAccent,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}
