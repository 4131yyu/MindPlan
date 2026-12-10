import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utility/user_session.dart';
import '../utility/task_data.dart';
import '../utility/category_data.dart';

/// Authentication backed by Firebase Auth and Firestore.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  static Future<void>? _googleInitialization;

  static const _usernameEmailDomain = 'mindplan.app';

  Future<UserCredential> registerWithEmailAndUsername(
    String email,
    String password,
    String username, {
    String? displayName,
  }) async {
    final normalizedUsername = username.trim().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedUsername.length < 3 ||
        !RegExp(r'^[a-z0-9._-]+$').hasMatch(normalizedUsername)) {
      throw const AuthInputException(
        'Username minimal 3 karakter dan hanya boleh berisi huruf, angka, titik, _ atau -.',
      );
    }
    if (password.length < 6) {
      throw const AuthInputException('Password minimal 6 karakter.');
    }
    final emailToUse =
        normalizedEmail.contains('@')
            ? normalizedEmail
            : '$normalizedUsername@$_usernameEmailDomain';
    if (!_isValidEmail(emailToUse)) {
      throw const AuthInputException('Format email tidak valid.');
    }

    final usernameRef = _firestore
        .collection('usernames')
        .doc(normalizedUsername);
    final profileCollection = _firestore.collection('users');
    UserCredential? credential;
    var usernameClaimed = false;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: emailToUse,
        password: password,
      );
      final user = credential.user;
      if (user == null) throw StateError('Firebase tidak mengembalikan akun.');
      await user.updateDisplayName(normalizedUsername);
      await _firestore.runTransaction<void>((transaction) async {
        final snapshot = await transaction.get(usernameRef);
        if (snapshot.exists) throw const UsernameAlreadyExistsException();
        transaction.set(usernameRef, {
          'uid': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      usernameClaimed = true;
      await profileCollection.doc(user.uid).set({
        'uid': user.uid,
        'username': normalizedUsername,
        'email': emailToUse,
        'name': normalizedUsername,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await user.sendEmailVerification();
      await _syncSession(
        user,
        username: normalizedUsername,
        name: normalizedUsername,
      );
      return credential;
    } catch (_) {
      // Clear the reservation/profile and Auth account if any later step failed.
      if (usernameClaimed && credential?.user != null) {
        try {
          await _firestore.runTransaction<void>((transaction) async {
            final snapshot = await transaction.get(usernameRef);
            if (snapshot.data()?['uid'] == credential!.user!.uid) {
              transaction.delete(usernameRef);
            }
          });
        } catch (error) {
          debugPrint('Username claim cleanup failed: $error');
        }
      }
      // Only roll back an account created by this registration call. Never
      // delete a pre-existing current session if account creation itself fails.
      final createdUser = credential?.user;
      if (createdUser != null) {
        try {
          await profileCollection.doc(createdUser.uid).delete();
        } catch (_) {}
        try {
          await createdUser.delete();
        } catch (error) {
          debugPrint('Firebase account rollback failed: $error');
        }
      }
      rethrow;
    }
  }

  Future<UserCredential> loginWithEmail(String email, String password) async {
    final input = email.trim().toLowerCase();
    if (!_isValidEmail(input)) {
      throw const AuthInputException('Masukkan alamat email yang valid.');
    }
    final credential = await _auth.signInWithEmailAndPassword(
      email: input,
      password: password,
    );
    final user = credential.user;
    if (user != null) await _syncSession(user);
    return credential;
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthInputException('Sesi login tidak ditemukan.');
    }
    if (user.emailVerified) return;
    await user.sendEmailVerification();
  }

  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> completeVerifiedEmailSignIn() async {
    final user = _auth.currentUser;
    if (user == null || !user.emailVerified) {
      throw const AuthInputException('Email belum terverifikasi.');
    }
    await _syncSession(user);
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // A Google session may not exist for email/password accounts.
    }
    await UserSession.instance.logout();
  }

  Future<UserCredential> signInWithGoogle() async {
    late final UserCredential result;
    if (kIsWeb) {
      result = await _auth.signInWithPopup(GoogleAuthProvider());
    } else {
      _googleInitialization ??= GoogleSignIn.instance.initialize();
      await _googleInitialization;
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        throw const AuthInputException(
          'Token Google tidak tersedia. Coba lagi.',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      result = await _auth.signInWithCredential(credential);
    }
    final user = result.user;
    if (user != null) await _syncSession(user);
    return result;
  }

  /// Permanently removes the active account and its user-owned data.
  Future<void> deleteAccount({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthInputException('Tidak ada akun yang sedang login.');
    }

    await _reauthenticateForDeletion(user, password: password);

    final uid = user.uid;
    final profileRef = _firestore.collection('users').doc(uid);
    final profileSnapshot = await profileRef.get();
    final username = profileSnapshot.data()?['username']?.toString().trim();

    Future<void> clearCollection(
      CollectionReference<Map<String, dynamic>> collection,
    ) async {
      while (true) {
        final snapshot = await collection.limit(450).get();
        if (snapshot.docs.isEmpty) break;
        final batch = _firestore.batch();
        for (final document in snapshot.docs) {
          batch.delete(document.reference);
        }
        await batch.commit();
      }
    }

    await clearCollection(profileRef.collection('tasks'));
    await clearCollection(profileRef.collection('categories'));
    DocumentReference<Map<String, dynamic>>? usernameRef;
    if (username != null && username.isNotEmpty) {
      final candidate = _firestore.collection('usernames').doc(username);
      final usernameSnapshot = await candidate.get();
      if (usernameSnapshot.data()?['uid'] == uid) usernameRef = candidate;
    }
    final batch = _firestore.batch();
    batch.delete(profileRef);
    if (usernameRef != null) batch.delete(usernameRef);
    await batch.commit();

    try {
      await user.delete();
    } on FirebaseAuthException catch (error) {
      if (error.code == 'requires-recent-login') {
        throw const AuthInputException(
          'Sesi belum cukup baru. Silakan autentikasi ulang dan coba kembali.',
        );
      }
      rethrow;
    }

    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Google sign-out may be unavailable when this account used another provider.
    }
    try {
      await _auth.signOut();
    } catch (_) {
      // The delete operation may already have signed out the Firebase user.
    }
    await UserSession.instance.logout();
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('mindplan.firstLoginDate');
  }

  Future<void> _reauthenticateForDeletion(
    User user, {
    required String? password,
  }) async {
    final providers = user.providerData.map((info) => info.providerId).toSet();

    if (providers.contains(GoogleAuthProvider.PROVIDER_ID)) {
      if (kIsWeb) {
        await user.reauthenticateWithPopup(GoogleAuthProvider());
        return;
      }

      _googleInitialization ??= GoogleSignIn.instance.initialize();
      await _googleInitialization;
      try {
        // Force a fresh Google authentication before generating Firebase creds.
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {
          // Firebase may be linked to Google while no Google SDK session exists.
        }
        const emailScope = 'https://www.googleapis.com/auth/userinfo.email';
        final googleUser = await GoogleSignIn.instance.authenticate(
          scopeHint: const [emailScope],
        );
        final idToken = googleUser.authentication.idToken;
        if (idToken == null) {
          throw const AuthInputException(
            'Token Google tidak tersedia. Coba autentikasi ulang.',
          );
        }
        var authorization = await googleUser.authorizationClient
            .authorizationForScopes(const [emailScope]);
        authorization ??= await googleUser.authorizationClient.authorizeScopes(
          const [emailScope],
        );
        final credential = GoogleAuthProvider.credential(
          accessToken: authorization.accessToken,
          idToken: idToken,
        );
        await user.reauthenticateWithCredential(credential);
      } on GoogleSignInException catch (error) {
        if (error.code == GoogleSignInExceptionCode.canceled) {
          throw const AccountDeletionCanceledException();
        }
        rethrow;
      }
      return;
    }

    if (providers.contains(EmailAuthProvider.PROVIDER_ID)) {
      final email = user.email;
      if (email == null || email.isEmpty) {
        throw const AuthInputException(
          'Email akun tidak tersedia untuk autentikasi ulang.',
        );
      }
      if (password == null || password.isEmpty) {
        throw const AccountDeletionPasswordRequiredException();
      }
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      return;
    }

    throw const AuthInputException(
      'Penyedia login akun ini belum didukung untuk hapus akun.',
    );
  }

  Future<void> _syncSession(User user, {String? username, String? name}) async {
    final profileRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await profileRef.get();
    final profile = snapshot.data() ?? <String, dynamic>{};
    final emailName = user.email?.split('@').first;
    final storedUsername = profile['username']?.toString().trim() ?? '';
    final storedName = profile['name']?.toString().trim() ?? '';
    final displayName = user.displayName?.trim() ?? '';
    final emailUsername = emailName?.trim() ?? '';
    final resolvedUsername =
        username ??
        (storedUsername.isNotEmpty
            ? storedUsername
            : (displayName.isNotEmpty
                ? displayName
                : (emailUsername.isNotEmpty ? emailUsername : user.uid)));
    final resolvedName =
        name ??
        (storedName.isNotEmpty
            ? storedName
            : (displayName.isNotEmpty
                ? displayName
                : (emailUsername.isNotEmpty ? emailUsername : 'Pengguna')));
    await profileRef.set({
      'uid': user.uid,
      'username': resolvedUsername,
      'email': user.email ?? '',
      'name': resolvedName,
      if (!snapshot.exists) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    UserSession.instance.login(
      resolvedUsername,
      resolvedName,
      userId: user.uid,
    );
    UserSession.instance.updateProfile(email: user.email ?? '');
    unawaited(bindCurrentUserTaskSync());
    unawaited(bindCurrentUserCategorySync());
  }

  static bool _isValidEmail(String email) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);

  static String messageFor(Object error) {
    if (error is AuthInputException) return error.message;
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'invalid-email' => 'Format email tidak valid.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' => 'Email/username atau password salah.',
        'email-already-in-use' => 'Email sudah terdaftar.',
        'weak-password' =>
          'Password terlalu lemah. Gunakan minimal 6 karakter.',
        'too-many-requests' => 'Terlalu banyak percobaan. Coba lagi nanti.',
        'network-request-failed' => 'Koneksi internet bermasalah.',
        _ => 'Autentikasi gagal. Silakan coba lagi.',
      };
    }
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'Akses Firestore ditolak. Periksa Firestore Security Rules.';
      }
      return 'Tidak dapat menghubungi layanan. Periksa koneksi lalu coba lagi.';
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }
}

class AuthInputException implements Exception {
  const AuthInputException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AccountDeletionCanceledException extends AuthInputException {
  const AccountDeletionCanceledException()
    : super('Autentikasi Google dibatalkan. Akun tidak dihapus.');
}

class AccountDeletionPasswordRequiredException extends AuthInputException {
  const AccountDeletionPasswordRequiredException()
    : super('Masukkan password untuk autentikasi ulang.');
}

class UsernameAlreadyExistsException extends AuthInputException {
  const UsernameAlreadyExistsException() : super('Username sudah digunakan.');
}
