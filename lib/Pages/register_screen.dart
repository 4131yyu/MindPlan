import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:project_application_uas/utility/notification.dart';
import '../utility/user_data.dart';
import '../utility/user_session.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  // FocusNode untuk setiap field
  final FocusNode fullNameFocusNode = FocusNode();
  final FocusNode usernameFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();
  final FocusNode confirmPasswordFocusNode = FocusNode();

  bool showPassword = false;
  bool showConfirmPassword = false;

  void _validateRegister() {
    if (_formKey.currentState!.validate()) {
      final fullName = fullNameController.text.trim();
      final username = usernameController.text.trim();
      final password = passwordController.text.trim();
      final confirmPassword = confirmPasswordController.text.trim();

      if (password != confirmPassword) {
        NotificationHelper.showError(
          context: context,
          message: 'Password tidak cocok',
        );
        return;
      }

      final registrationSuccess = registerUser(username, password, fullName);
      if (registrationSuccess) {
        UserSession.instance.login(
          username,
          fullName,
          nim: '',
          jurusan: '',
        );
      }

      if (registrationSuccess) {
        NotificationHelper.showSuccess(
          context: context,
          message: "Registrasi berhasil! Silahkan login.",
        );
        Navigator.pop(context);
      } else {
        NotificationHelper.showWarning(
          context: context,
          message: "Username sudah digunakan",
        );
      }
    }
  }

  @override
  void dispose() {
    fullNameController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    fullNameFocusNode.dispose();
    usernameFocusNode.dispose();
    passwordFocusNode.dispose();
    confirmPasswordFocusNode.dispose();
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
                      'Daftar akun baru untuk memulai',
                      style: TextStyle(fontSize: 14.sp, color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                  SizedBox(height: 32.h),

                  // Nama Lengkap Field
                  Text(
                    'Nama Lengkap',
                    style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                  ),
                  SizedBox(height: 12.h),
                  TextFormField(
                        controller: fullNameController,
                        focusNode: fullNameFocusNode,
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (value) {
                          if (usernameFocusNode.canRequestFocus) {
                            usernameFocusNode.requestFocus();
                          }
                        },
                        validator:
                            (value) =>
                                value == null || value.isEmpty
                                    ? 'Nama lengkap wajib diisi'
                                    : null,
                        decoration: _inputDecoration(context,
                          'Masukkan Nama Lengkap Anda!',
                        ).copyWith(
                          prefixIcon: Icon(Icons.person_outline, color: colorScheme.onSurfaceVariant),
                          hintStyle: TextStyle(fontSize: 16.sp, color: colorScheme.onSurfaceVariant),
                        ),
                        autofocus: true,
                      )
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .slideY(begin: 0.3, end: 0),
                  SizedBox(height: 16.h),

                  // Username Field
                  Text(
                    'Email atau Username',
                    style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                  ),
                  SizedBox(height: 12.h),
                  TextFormField(
                        controller: usernameController,
                        focusNode: usernameFocusNode,
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (value) {
                          if (passwordFocusNode.canRequestFocus) {
                            passwordFocusNode.requestFocus();
                          }
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Username wajib diisi';
                          }
                          if (value.length < 3) {
                            return 'Username minimal 3 karakter';
                          }
                          return null;
                        },
                        decoration: _inputDecoration(context,
                          'Masukkan email atau username',
                        ).copyWith(
                          prefixIcon: Icon(Icons.person, color: colorScheme.onSurfaceVariant),
                          hintStyle: TextStyle(fontSize: 16.sp, color: colorScheme.onSurfaceVariant),
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 600.ms)
                      .slideY(begin: 0.3, end: 0),
                  SizedBox(height: 16.h),
                  // Password Field
                  Text(
                    'Password',
                    style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                  ),
                  SizedBox(height: 12.h),
                  TextFormField(
                        controller: passwordController,
                        focusNode: passwordFocusNode,
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (value) {
                          if (confirmPasswordFocusNode.canRequestFocus) {
                            confirmPasswordFocusNode.requestFocus();
                          }
                        },
                        obscureText: !showPassword,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password wajib diisi';
                          }
                          if (value.length < 6) {
                            return 'Password minimal 6 karakter';
                          }
                          return null;
                        },
                        decoration: _inputDecoration(context,
                          'Masukkan Password Anda!',
                        ).copyWith(
                          hintStyle: TextStyle(fontSize: 16.sp, color: colorScheme.onSurfaceVariant),
                          prefixIcon: Icon(Icons.key, color: colorScheme.onSurfaceVariant),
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
                      )
                      .animate()
                      .fadeIn(duration: 700.ms)
                      .slideY(begin: 0.3, end: 0),
                  SizedBox(height: 16.h),

                  // Confirm Password Field
                  Text(
                    'Konfirmasi Password',
                    style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                  ),
                  SizedBox(height: 12.h),
                  TextFormField(
                    controller: confirmPasswordController,
                    focusNode: confirmPasswordFocusNode,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (value) {
                      // Langsung proses registrasi ketika Enter ditekan di field terakhir
                      _validateRegister();
                    },
                    obscureText: !showConfirmPassword,
                    validator:
                        (value) =>
                            value == null || value.isEmpty
                                ? 'Konfirmasi password wajib diisi'
                                : null,
                    decoration: _inputDecoration(context,
                      'Konfirmasi Password Anda!',
                    ).copyWith(
                      hintStyle: TextStyle(fontSize: 16.sp, color: colorScheme.onSurfaceVariant),
                      prefixIcon: Icon(Icons.key, color: colorScheme.onSurfaceVariant),
                      suffixIcon: IconButton(
                        icon: Icon(
                          showConfirmPassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        onPressed: () {
                          setState(() {
                            showConfirmPassword = !showConfirmPassword;
                          });
                        },
                      ),
                    ),
                  ).animate().fadeIn(duration: 800.ms).slideY(begin: 0.3, end: 0),
                  SizedBox(height: 24.h),

                  // Register Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _validateRegister,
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
                        'Daftar',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 24.h),

                  // Back to Login
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Sudah punya akun?',
                        style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.onSurfaceVariant),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Login'),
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
