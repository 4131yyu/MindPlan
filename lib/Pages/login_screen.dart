import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:project_application_uas/Pages/main_page.dart';
// import 'HomePage.dart';
import 'register_screen.dart';
import 'package:project_application_uas/utility/user_session.dart';
import 'package:project_application_uas/utility/notification.dart';
import 'package:project_application_uas/utility/task_data.dart';
import 'package:project_application_uas/services/auth_service.dart';
import '../utility/themed_surface.dart';
import '../utility/progress_button_content.dart';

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
  bool _isLoading = false;
  bool _loginSucceeded = false;
  bool _isGoogleLoading = false;
  final TextEditingController _resetEmailController = TextEditingController();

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

      setState(() {
        _isLoading = true;
        _loginSucceeded = false;
      });
      try {
        final verified = await keepProgressVisible(() async {
          await AuthService().loginWithEmail(username, password);
          final isVerified = await AuthService().checkEmailVerified();
          if (isVerified) await migrateUnownedTasksToActiveUser();
          return isVerified;
        }());
        if (!verified) {
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/verify-email');
          return;
        }
        if (!mounted) return;
        setState(() => _loginSucceeded = true);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        String currentUserName = UserSession.instance.currentFullName;
        if (!mounted) return;
        NotificationHelper.showSuccess(
          context: context,
          title: "Login berhasil!",
          message: "Selamat datang, \n$currentUserName",
          duration: const Duration(seconds: 3),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainPage()),
        );
      } catch (error) {
        if (!mounted) return;
        NotificationHelper.showError(
          context: context,
          title: "Login Gagal!",
          message: AuthService.messageFor(error),
          duration: const Duration(seconds: 3),
        );
        _resetForm();
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() => _isGoogleLoading = true);
    try {
      await AuthService().signInWithGoogle();
      await migrateUnownedTasksToActiveUser();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainPage()),
      );
    } catch (error) {
      if (!mounted) return;
      NotificationHelper.showError(
        context: context,
        title: 'Login Google gagal',
        message: AuthService.messageFor(error),
        duration: const Duration(seconds: 3),
      );
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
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
    _resetEmailController.dispose();
    usernameFocusNode.dispose();
    passwordFocusNode.dispose();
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
                            'Silahkan login untuk melanjutkan.',
                            style: TextStyle(
                              fontSize: 14,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        SizedBox(height: 32),
                        Text(
                          'Email',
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
                              validator:
                                  (value) =>
                                      value == null || value.trim().isEmpty
                                          ? 'Email wajib diisi'
                                          : !RegExp(
                                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                            ).hasMatch(value.trim())
                                          ? 'Format email tidak valid'
                                          : null,
                              decoration: _inputDecoration(
                                context,
                                'Masukkan email Anda',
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
                            .fadeIn(duration: 500.ms)
                            .slideY(begin: 0.3, end: 0),
                        SizedBox(height: 16),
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
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (value) {
                                _validateLogin();
                              },
                              obscureText: !showPassword,
                              validator:
                                  (value) =>
                                      value == null || value.isEmpty
                                          ? 'Password wajib diisi'
                                          : null,
                              decoration: _inputDecoration(
                                context,
                                'Masukkan Password Anda!',
                              ).copyWith(
                                hintStyle: TextStyle(
                                  fontSize: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                prefixIcon: Icon(
                                  Icons.lock_person_outlined,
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
                            .fadeIn(duration: 600.ms)
                            .slideY(begin: 0.3, end: 0),
                        SizedBox(height: 24),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _showPasswordResetDialog,
                            style: TextButton.styleFrom(
                              foregroundColor: colorScheme.primary,
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Lupa kata sandi?'),
                          ),
                        ),
                        SizedBox(height: 16),
                        SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed:
                                _isLoading || _loginSucceeded || _isGoogleLoading
                                    ? null
                                    : _validateLogin,
                            style: ElevatedButton.styleFrom(
                              animationDuration: const Duration(milliseconds: 280),
                              backgroundColor: _loginSucceeded
                                  ? colorScheme.tertiaryContainer
                                  : colorScheme.primary,
                              foregroundColor: _loginSucceeded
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
                              isSuccess: _loginSucceeded,
                              label: 'Login',
                              loadingLabel: 'Memproses login...',
                              successLabel: 'Berhasil',
                              labelStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 24),
                        OutlinedButton.icon(
                          onPressed:
                              _isLoading || _isGoogleLoading
                                  ? null
                                  : _loginWithGoogle,
                          icon:
                              _isGoogleLoading
                                  ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: const CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : const Icon(Icons.account_circle_outlined),
                          label: Text(
                            _isGoogleLoading
                                ? 'Menghubungkan...'
                                : 'Lanjutkan dengan Google',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colorScheme.onSurface,
                            side: BorderSide(color: colorScheme.outlineVariant),
                            minimumSize: Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Belum daftar?',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            SizedBox(width: 48),
                            SizedBox(
                              height: 50,
                              child: OutlinedButton(
                                onPressed: () {
                                  _navigateToRegister();
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: colorScheme.primary,
                                  side: BorderSide(
                                    color: colorScheme.outlineVariant,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 24,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  'Daftar',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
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
      ),
      ),
    );
  }

  void _showPasswordResetDialog() {
    _resetEmailController.text = usernameController.text.trim();
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return ThemedAlertDialog(
          backgroundColor: scheme.surfaceContainerLow,
          title: const Text('Atur ulang kata sandi'),
          content: TextField(
            controller: _resetEmailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => _sendPasswordReset(dialogContext),
              child: const Text('Kirim Tautan Reset'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _sendPasswordReset(BuildContext dialogContext) async {
    final email = _resetEmailController.text.trim();
    if (email.isEmpty || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      NotificationHelper.showWarning(
        context: context,
        message: 'Masukkan alamat email yang valid.',
      );
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!dialogContext.mounted) return;
      Navigator.pop(dialogContext);
      NotificationHelper.showSuccess(
        context: dialogContext,
        message: 'Tautan reset dikirim ke $email.',
      );
    } on FirebaseAuthException catch (error) {
      if (!dialogContext.mounted) return;
      NotificationHelper.showError(
        context: dialogContext,
        message: error.message ?? 'Gagal mengirim tautan reset.',
      );
    }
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
