import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'category_data.dart';
import 'task_data.dart';
import 'user_data.dart';

const _sessionKeys = [
  'mindplan.session.loggedIn',
  'mindplan.session.userId',
  'mindplan.session.name',
  'mindplan.session.nim',
  'mindplan.session.jurusan',
  'mindplan.session.username',
  'mindplan.session.email',
  'mindplan.session.location',
  'mindplan.session.bio',
  'mindplan.session.handle',
  'mindplan.session.profession',
];

class UserSession {
  static UserSession? _instance;
  static UserSession get instance => _instance ??= UserSession._();

  String _firstLoginDate = '';
  String _userId = '';
  String _nim = '';
  String _jurusan = '';
  String _profession = '';
  String get firstLoginDate => _firstLoginDate;
  String get userId => _userId;
  String get profession => _profession;

  void setProfession(String value) {
    _profession = value;
    _persist();
  }

  void setStudentDetails({String? nim, String? jurusan}) {
    if (nim != null) _nim = nim;
    if (jurusan != null) _jurusan = jurusan;
    _persist();
  }

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_sessionKeys[0]) != true) return;
    _currentUsername = prefs.getString(_sessionKeys[5]);
    _userId = prefs.getString(_sessionKeys[1]) ?? _currentUsername ?? '';
    _currentFullName = prefs.getString(_sessionKeys[2]);
    _nim = prefs.getString(_sessionKeys[3]) ?? '';
    _jurusan = prefs.getString(_sessionKeys[4]) ?? '';
    _currentEmail = prefs.getString(_sessionKeys[6]);
    _currentLocation = prefs.getString(_sessionKeys[7]);
    _currentBio = prefs.getString(_sessionKeys[8]);
    _currentHandle = prefs.getString(_sessionKeys[9]);
    _profession = prefs.getString(_sessionKeys[10]) ?? '';
    _firstLoginDate = prefs.getString('mindplan.firstLoginDate') ?? '';
    final account = getUserData(_currentUsername ?? '');
    if (account != null) {
      _currentFullName ??= account['fullName'];
      _nim = account['nim'] ?? _nim;
      _jurusan = account['jurusan'] ?? _jurusan;
      _profession = account['profession'] ?? _profession;
      _currentBio ??= account['bio'];
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_sessionKeys[0], isLoggedIn);
    await prefs.setString(_sessionKeys[1], _userId);
    await prefs.setString(_sessionKeys[2], currentFullName);
    await prefs.setString(_sessionKeys[3], _nim);
    await prefs.setString(_sessionKeys[4], _jurusan);
    await prefs.setString(_sessionKeys[5], currentUsername);
    await prefs.setString(_sessionKeys[6], currentEmail);
    await prefs.setString(_sessionKeys[7], currentLocation);
    await prefs.setString(_sessionKeys[8], currentBio);
    await prefs.setString(_sessionKeys[9], currentHandle);
    await prefs.setString(_sessionKeys[10], _profession);
  }

  void setFirstLoginDate(String date) {
    _firstLoginDate = date;
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setString('mindplan.firstLoginDate', date),
    );
  }

  UserSession._();

  // Data user yang sedang login
  String? _currentUsername;
  String? _currentFullName;
  String? _currentEmail;
  String? _currentLocation;
  String? _currentBio;
  String? _currentHandle;

  // Getter untuk data user
  String get currentUsername => _currentUsername ?? '';
  String get currentFullName => _currentFullName ?? '';
  String get currentEmail => _currentEmail ?? '';
  String get currentLocation => _currentLocation ?? '';
  String get currentBio => _currentBio ?? '';
  String get currentHandle => _currentHandle ?? '';

  // Setter untuk login
  void login(
    String username,
    String fullName, {
    String? userId,
    String nim = '',
    String jurusan = '',
  }) {
    _currentUsername = username;
    _userId = userId ?? username;
    _nim = nim;
    _jurusan = jurusan;
    _profession = '';
    _currentFullName = fullName;
    _currentHandle = '@$username';
    _currentEmail = ''; // Bisa diisi nanti di profile
    _currentLocation = '';
    _currentBio = '';
    _persist();
  }

  // Setter untuk update profile
  void updateProfile({
    String? fullName,
    String? email,
    String? location,
    String? bio,
    String? handle,
  }) {
    if (fullName != null) _currentFullName = fullName;
    if (email != null) _currentEmail = email;
    if (location != null) _currentLocation = location;
    if (bio != null) _currentBio = bio;
    if (handle != null) _currentHandle = handle;
    _persist();
  }

  // Logout
  Future<void> logout() async {
    final previousUserId = _userId;
    _currentUsername = null;
    _currentFullName = null;
    _currentEmail = null;
    _currentLocation = null;
    _currentBio = null;
    _currentHandle = null;
    _userId = '';
    _nim = '';
    _jurusan = '';
    _profession = '';
    _firstLoginDate = '';
    final prefs = await SharedPreferences.getInstance();
    for (final key in _sessionKeys) {
      await prefs.remove(key);
    }
    await clearTaskCacheForUser(previousUserId, removePersisted: true);
    await clearCategoryCacheForUser(previousUserId, removePersisted: true);
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      // Local session and cache are still cleared if Firebase is unavailable.
    }
  }

  // Check apakah user sudah login
  bool get isLoggedIn => _currentUsername != null;
}
