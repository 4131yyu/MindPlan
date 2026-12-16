import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../utility/page_header.dart';
import '../utility/notification.dart';

class EmailVerificationPage extends StatefulWidget {
  const EmailVerificationPage({super.key});

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  static const _cooldownLength = 45;
  Timer? _timer;
  int _cooldown = 0;
  bool _checking = false;
  bool _sending = false;
  String get _email => FirebaseAuth.instance.currentUser?.email ?? '';

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _cooldownLength);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _checkStatus() async {
    setState(() => _checking = true);
    try {
      final verified = await AuthService().checkEmailVerified();
      if (!mounted) return;
      if (verified) {
        await AuthService().completeVerifiedEmailSignIn();
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      } else {
        NotificationHelper.showInfo(
          context: context,
          message: 'Email belum terverifikasi. Periksa kotak masuk Anda.',
        );
      }
    } catch (error) {
      if (mounted) {
        NotificationHelper.showError(
          context: context,
          message: AuthService.messageFor(error),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      await AuthService().sendEmailVerification();
      if (!mounted) return;
      _startCooldown();
      NotificationHelper.showSuccess(
        context: context,
        message: 'Email verifikasi berhasil dikirim ulang.',
      );
    } catch (error) {
      if (mounted) {
        NotificationHelper.showError(
          context: context,
          message: AuthService.messageFor(error),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _signOut() async {
    await AuthService().signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/get-started', (_) => false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: const MindPlanPageHeader(title: 'Verifikasi Email'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.mark_email_unread_outlined,
                  size: 64,
                  color: scheme.primary,
                ),
                const SizedBox(height: 20),
                Text(
                  'Periksa email Anda',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Kami mengirim tautan verifikasi ke:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Text(
                  _email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: _checking ? null : _checkStatus,
                  icon:
                      _checking
                          ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Icon(Icons.verified_outlined),
                  label: const Text('Cek Status Verifikasi'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _sending || _cooldown > 0 ? null : _resend,
                  icon: const Icon(Icons.mark_email_read_outlined),
                  label: Text(
                    _sending
                        ? 'Mengirim...'
                        : _cooldown > 0
                        ? 'Kirim Ulang (${_cooldown}s)'
                        : 'Kirim Ulang Email',
                  ),
                ),
                const SizedBox(height: 18),
                TextButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.switch_account_outlined),
                  label: const Text('Keluar / Ganti Akun'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
