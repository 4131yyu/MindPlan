import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:project_application_uas/Pages/main_page.dart';
// import 'HomePage.dart';
import 'register_screen.dart';
import 'package:project_application_uas/utility/user_data.dart';
import 'package:project_application_uas/utility/user_session.dart';
import 'package:project_application_uas/utility/notification.dart';
import 'package:project_application_uas/utility/task_data.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // FocusNode untuk mengontrol fokus field
  final FocusNode usernameFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();

  bool showPassword = false;

  void _resetForm() {
    usernameController.clear();
    passwordController.clear();
    _formKey.currentState?.reset();
    setState(() {
      showPassword = false;
    });
    // Reset fokus ke field pertama
    usernameFocusNode.requestFocus();
  }

  Future<void> _validateLogin() async {
    if (_formKey.currentState!.validate()) {
      final username = usernameController.text.trim();
      final password = passwordController.text.trim();

      // Coba login dengan data yang terdaftar
      bool loginSuccess = loginUser(username, password);

      if (loginSuccess) {
        await migrateUnownedTasksToActiveUser();
        String currentUserName = UserSession.instance.currentFullName;
        NotificationHelper.showSuccess(
          context: context,
          title: "Login berhasil!",
          message: "Selamat datang, \n$currentUserName",
          duration: const Duration(seconds: 3),
        );
        Future.delayed(const Duration(seconds: 1), () {
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainPage()),
          );
        });
      } else {
        NotificationHelper.showError(
          context: context,
          title: "Login Gagal!",
          message: "Username atau Password salah",
          duration: const Duration(seconds: 3),
        );
        _resetForm();
      }
    }
  }

  void _navigateToRegister() async {
    _resetForm();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RegisterScreen()),
    );
    _resetForm();
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    usernameFocusNode.dispose();
    passwordFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
                child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 8.h),
                  Center(
                    child: Container(
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          height: 68.r,
                          width: 68.r,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20.r),
                            child: Image.asset(
                              'assets/icons/1024.png',
                              width: 68.r,
                              height: 68.r,
                              fit: BoxFit.contain,
                            ),
                          ),
                        )
                        .animate()
                        .fadeIn(duration: 600.ms)
                        .scale(
                          begin: const Offset(0.9, 0.9),
                          end: const Offset(1, 1),
                        )
                        .slideY(begin: 0.4, end: 0, duration: 800.ms),
                  ),
                  SizedBox(height: 20.h),
                  Center(
                    child: Text(
                      'MindPlan',
                      style: TextStyle(
                        fontSize: 28.sp,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Center(
                    child: Text(
                      'Silahkan login untuk melanjutkan.',
                      style: TextStyle(fontSize: 14.sp, color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                  SizedBox(height: 32.h),
                  Text(
                    'Username',
                    style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                  ),
                  SizedBox(height: 12.h),
                  TextFormField(
                        controller: usernameController,
                        focusNode: usernameFocusNode,
                        textInputAction:
                            TextInputAction.next,
                        onFieldSubmitted: (value) {
                          if (passwordFocusNode.canRequestFocus) {
                            passwordFocusNode.requestFocus();
                          }
                        },
                        validator:
                            (value) =>
                                value == null || value.isEmpty
                                    ? 'Username wajib diisi'
                                    : null,
                        decoration: _inputDecoration(context,
                          'Masukkan Username Anda!',
                        ).copyWith(
                          prefixIcon: Icon(Icons.person, color: colorScheme.onSurfaceVariant),
                          hintStyle: TextStyle(fontSize: 16.sp, color: colorScheme.onSurfaceVariant),
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .slideY(begin: 0.3, end: 0),
                  SizedBox(height: 16.h),
                  Text(
                    'Password',
                    style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                  ),
                  SizedBox(height: 12.h),
                  TextFormField(
                    controller: passwordController,
                    focusNode: passwordFocusNode,
                    textInputAction:
                        TextInputAction.done,
                    onFieldSubmitted: (value) {
                      _validateLogin();
                    },
                    obscureText: !showPassword,
                    validator:
                        (value) =>
                            value == null || value.isEmpty
                                ? 'Password wajib diisi'
                                : null,
                    decoration: _inputDecoration(context,
                      'Masukkan Password Anda!',
                    ).copyWith(
                      hintStyle: TextStyle(fontSize: 16.sp, color: colorScheme.onSurfaceVariant),
                      prefixIcon: Icon(Icons.lock_person_outlined, color: colorScheme.onSurfaceVariant),
                      suffixIcon: IconButton(
                        icon: Icon(
                          showPassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        onPressed: () {
                          setState(() {
                            showPassword = !showPassword;
                          });
                        },
                      ),
                    ),
                  ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.3, end: 0),
                  SizedBox(height: 24.h),
                  SizedBox(
                    height: 56.h,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _validateLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Login',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 24.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Belum daftar?',
                        style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurfaceVariant),
                      ),
                      SizedBox(width: 48.w),
                      SizedBox(
                        height: 50.h,
                        child: OutlinedButton(
                          onPressed: () {
                            _navigateToRegister();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colorScheme.primary,
                            side: BorderSide(color: colorScheme.outlineVariant),
                            padding: EdgeInsets.symmetric(horizontal: 24.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          child: Text(
                            'Daftar',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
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

  InputDecoration _inputDecoration(BuildContext context, String hint) {
    final colorScheme = Theme.of(context).colorScheme;
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest,
      hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
    );
  }
}
