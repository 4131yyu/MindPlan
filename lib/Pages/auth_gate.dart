import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'email_verification_page.dart';
import 'get_started_page.dart';
import 'main_page.dart';
import 'splash_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const SplashScreen();
        }
        if (snapshot.hasError) return const GetStartedPage();

        final user = snapshot.data;
        if (user == null) return const GetStartedPage();

        final needsEmailVerification =
            user.providerData.any(
              (provider) =>
                  provider.providerId == EmailAuthProvider.PROVIDER_ID,
            ) &&
            !user.emailVerified;
        return needsEmailVerification
            ? const EmailVerificationPage()
            : const MainPage();
      },
    );
  }
}
