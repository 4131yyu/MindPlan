import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'login_screen.dart';
import 'main_page.dart';
import '../utility/user_session.dart';
import 'email_verification_page.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _continueAfterSplash();
  }

  Future<void> _continueAfterSplash() async {
    await Future<void>.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;

    final firebaseUser = FirebaseAuth.instance.currentUser;
    final isUnverifiedEmail = firebaseUser != null &&
        firebaseUser.providerData.any((provider) => provider.providerId == 'password') &&
        !firebaseUser.emailVerified;
    final destination = isUnverifiedEmail
        ? const EmailVerificationPage()
        : UserSession.instance.isLoggedIn
        ? const MainPage()
        : const LoginScreen();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 76.r,
                height: 76.r,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(22.r),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22.r),
                  child: Image.asset(
                    'assets/icons/1024.png',
                    width: 76.r,
                    height: 76.r,
                    fit: BoxFit.cover,
                  ),
                ),
              )
                  .animate()
                  .fadeIn(duration: 450.ms)
                  .scale(
                    begin: const Offset(.92, .92),
                    end: const Offset(1, 1),
                  ),
              SizedBox(height: 18.h),
              Text(
                'MindPlan',
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                  letterSpacing: -.4,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Rencanakan dengan lebih tenang',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
