import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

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
        'name':
            displayName?.trim().isNotEmpty == true
                ? displayName!.trim()
                : normalizedUsername,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _syncSession(
        user,
        username: normalizedUsername,
        name:
            displayName?.trim().isNotEmpty == true
                ? displayName!.trim()
                : normalizedUsername,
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

  Future<void> _syncSession(User user, {String? username, String? name}) async {
    final profileRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await profileRef.get();
    final profile = snapshot.data() ?? <String, dynamic>{};
    final resolvedName =
        name ??
        (profile['name'] as String?) ??
        user.displayName ??
        user.email?.split('@').first ??
        'Pengguna';
    final resolvedUsername =
        username ??
        (profile['username'] as String?) ??
        user.email?.split('@').first.toLowerCase() ??
        user.uid;
    if (!snapshot.exists) {
      await profileRef.set({
        'uid': user.uid,
        'username': resolvedUsername,
        'email': user.email ?? '',
        'name': resolvedName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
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

class UsernameAlreadyExistsException extends AuthInputException {
  const UsernameAlreadyExistsException() : super('Username sudah digunakan.');
}
