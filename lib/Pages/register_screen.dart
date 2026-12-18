import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:project_application_uas/utility/notification.dart';
import '../services/auth_service.dart';
import '../utility/themed_surface.dart';
import '../utility/progress_button_content.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  // FocusNode untuk setiap field
  final FocusNode fullNameFocusNode = FocusNode();
  final FocusNode emailFocusNode = FocusNode();
  final FocusNode usernameFocusNode = FocusNode();
  final FocusNode passwordFocusNode = FocusNode();
  final FocusNode confirmPasswordFocusNode = FocusNode();

  bool showPassword = false;
  bool showConfirmPassword = false;
  bool _isLoading = false;
  bool _registerSucceeded = false;

  Future<void> _validateRegister() async {
    if (_formKey.currentState!.validate()) {
      final fullName = fullNameController.text.trim();
      final email = emailController.text.trim();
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

      setState(() {
        _isLoading = true;
        _registerSucceeded = false;
      });
      try {
        await keepProgressVisible(AuthService().registerWithEmailAndUsername(
          email,
          password,
          username,
          displayName: fullName,
        ));
        if (!mounted) return;
        setState(() => _registerSucceeded = true);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        if (!mounted) return;
        NotificationHelper.showSuccess(
          context: context,
          message: "Akun dibuat. Silakan verifikasi email untuk melanjutkan.",
        );
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/verify-email',
          (_) => false,
        );
      } catch (error) {
        if (!mounted) return;
        NotificationHelper.showError(
          context: context,
          message: AuthService.messageFor(error),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    fullNameController.dispose();
    emailController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    fullNameFocusNode.dispose();
    emailFocusNode.dispose();
    usernameFocusNode.dispose();
    passwordFocusNode.dispose();
    confirmPasswordFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ThemedScaffoldBackground(
      child: GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(context).bottom + 32,
                  ),
                  child: ThemedCard(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: 8),
                        Center(
                          child: Container(
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                height: 68,
                                width: 68,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: Image.asset(
                                    'assets/icons/1024.png',
                                    width: 68,
                                    height: 68,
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
                        SizedBox(height: 20),
                        Center(
                          child: Text(
                            'MindPlan',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        SizedBox(height: 8),
                        Center(
                          child: Text(
                            'Daftar akun baru untuk memulai',
                            style: TextStyle(
                              fontSize: 14,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        SizedBox(height: 32),

                        // Nama Lengkap Field
                        Text(
                          'Nama Lengkap',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 12),
                        TextFormField(
                              controller: fullNameController,
                              focusNode: fullNameFocusNode,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (value) {
                                if (emailFocusNode.canRequestFocus) {
                                  emailFocusNode.requestFocus();
                                }
                              },
                              validator:
                                  (value) =>
                                      value == null || value.isEmpty
                                          ? 'Nama lengkap wajib diisi'
                                          : null,
                              decoration: _inputDecoration(
                                context,
                                'Masukkan Nama Lengkap Anda!',
                              ).copyWith(
                                prefixIcon: Icon(
                                  Icons.person_outline,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                hintStyle: TextStyle(
                                  fontSize: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              autofocus: true,
                            )
                            .animate()
                            .fadeIn(duration: 500.ms)
                            .slideY(begin: 0.3, end: 0),
                        SizedBox(height: 16),

                        Text(
                          'Email',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 12),
                        TextFormField(
                              controller: emailController,
                              focusNode: emailFocusNode,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted:
                                  (_) => usernameFocusNode.requestFocus(),
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (email.isEmpty) return 'Email wajib diisi';
                                if (!RegExp(
                                  r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                ).hasMatch(email)) {
                                  return 'Format email tidak valid';
                                }
                                return null;
                              },
                              decoration: _inputDecoration(
                                context,
                                'nama@email.com',
                              ).copyWith(
                                prefixIcon: Icon(
                                  Icons.alternate_email,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 550.ms)
                            .slideY(begin: 0.3, end: 0),
                        SizedBox(height: 16),

                        // Username Field
                        Text(
                          'Username',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 12),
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
                                if (value.length < 3 ||
                                    !RegExp(
                                      r'^[a-zA-Z0-9._-]+$',
                                    ).hasMatch(value)) {
                                  return 'Gunakan minimal 3 karakter: huruf, angka, titik, _ atau -';
                                }
                                return null;
                              },
                              decoration: _inputDecoration(
                                context,
                                'Buat username',
                              ).copyWith(
                                prefixIcon: Icon(
                                  Icons.person,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                hintStyle: TextStyle(
                                  fontSize: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 600.ms)
                            .slideY(begin: 0.3, end: 0),
                        SizedBox(height: 16),
                        // Password Field
                        Text(
                          'Password',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 12),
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
                              decoration: _inputDecoration(
                                context,
                                'Masukkan Password Anda!',
                              ).copyWith(
                                hintStyle: TextStyle(
                                  fontSize: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                prefixIcon: Icon(
                                  Icons.key,
                                  color: colorScheme.onSurfaceVariant,
                                ),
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
                        SizedBox(height: 16),

                        // Confirm Password Field
                        Text(
                          'Konfirmasi Password',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 12),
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
                              decoration: _inputDecoration(
                                context,
                                'Konfirmasi Password Anda!',
                              ).copyWith(
                                hintStyle: TextStyle(
                                  fontSize: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                prefixIcon: Icon(
                                  Icons.key,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    showConfirmPassword
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      showConfirmPassword =
                                          !showConfirmPassword;
                                    });
                                  },
                                ),
                              ),
                            )
                            .animate()
                            .fadeIn(duration: 800.ms)
                            .slideY(begin: 0.3, end: 0),
                        SizedBox(height: 24),

                        // Register Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading || _registerSucceeded
                                ? null
                                : _validateRegister,
                            style: ElevatedButton.styleFrom(
                              animationDuration: const Duration(milliseconds: 280),
                              backgroundColor: _registerSucceeded
                                  ? colorScheme.tertiaryContainer
                                  : colorScheme.primary,
                              foregroundColor: _registerSucceeded
                                  ? colorScheme.onTertiaryContainer
                                  : colorScheme.onPrimary,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: ProgressButtonContent(
                              isLoading: _isLoading,
                              isSuccess: _registerSucceeded,
                              label: 'Daftar',
                              loadingLabel: 'Membuat akun...',
                              successLabel: 'Berhasil',
                              labelStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 24),

                        // Back to Login
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Sudah punya akun?',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurfaceVariant,
                              ),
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
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }
}
