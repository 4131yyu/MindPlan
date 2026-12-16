import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'Pages/main_page.dart';
import 'Pages/auth_gate.dart';
import 'Pages/get_started_page.dart';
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
import 'package:cloud_firestore/cloud_firestore.dart';
import 'Pages/email_verification_page.dart';
import 'utility/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );
  } catch (e) {
    debugPrint('Firestore persistence configuration skipped: $e');
  }

  await initializeDateFormatting('id_ID', null);
  await initializeTaskStorage();
  await initializeCategoryStorage();
  await initializeUserStorage();
  await UserSession.instance.restore();
  await ReminderService.instance.init();
  await bindCurrentUserTaskSync();
  await ReminderService.instance.rescheduleTasks(currentUserTasks);
  await bindCurrentUserCategorySync();
  await AppSettings.initialize();
  await AppTheme.initialize();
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
              (context, mode, _) => ValueListenableBuilder<AppColorPalette>(
                valueListenable: AppTheme.colorPalette,
                builder:
                    (context, _, _) => ValueListenableBuilder<AppUiStyle>(
                      valueListenable: AppTheme.uiStyle,
                      builder:
                          (context, _, _) => MaterialApp(
                            home: const AuthGate(),
                            themeMode: mode,
                            theme: AppTheme.themeData(Brightness.light),
                            darkTheme: AppTheme.themeData(Brightness.dark),
                            debugShowCheckedModeBanner: false,
                            title: 'MindPlan',
                            routes: {
                              '/home': (context) => const MainPage(),
                              '/get-started':
                                  (context) => const GetStartedPage(),
                              '/login': (context) => const LoginScreen(),
                              '/register': (context) => const RegisterScreen(),
                              '/verify-email':
                                  (context) => const EmailVerificationPage(),
                              '/profile': (context) => const ProfilePage(),
                            },
                          ),
                    ),
              ),
        );
      },
    );
  }
}
