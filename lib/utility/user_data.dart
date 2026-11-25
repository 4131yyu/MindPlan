// File: utility/user_data.dart (updated)
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'user_session.dart';

// Existing user data structure
final List<Map<String, String>> _users = [];
const _usersStorageKey = 'mindplan.users.v1';

Future<void> initializeUserStorage() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_usersStorageKey);
  if (raw == null) return;
  try {
    final data = jsonDecode(raw);
    if (data is List) {
      _users
        ..clear()
        ..addAll(
          data.whereType<Map>().map((row) => Map<String, String>.from(row)),
        );
    }
  } on FormatException {
    // Keep the app usable if a previous preference was corrupted.
  }
}

Future<void> _saveUsers() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_usersStorageKey, jsonEncode(_users));
}

bool registerUser(String username, String password, String fullName) {
  // Check if username already exists
  for (var user in _users) {
    if (user['username'] == username) {
      return false; // Username already exists
    }
  }

  // Add new user
  _users.add({
    'username': username,
    'password': password,
    'fullName': fullName,
    'nim': '',
    'jurusan': '',
    'profession': '',
    'bio': '',
    'email': '',
    'handle': '@$username',
    'location': '',
  });
  _saveUsers();
  return true; // Registration successful
}

Future<void> updateRegisteredUserProfile({
  required String username,
  String? fullName,
  String? email,
  String? handle,
  String? location,
  String? nim,
  String? jurusan,
  String? profession,
  String? bio,
}) async {
  final index = _users.indexWhere((user) => user['username'] == username);
  if (index < 0) return;
  if (fullName != null) _users[index]['fullName'] = fullName;
  if (email != null) _users[index]['email'] = email;
  if (handle != null) _users[index]['handle'] = handle;
  if (location != null) _users[index]['location'] = location;
  if (nim != null) _users[index]['nim'] = nim;
  if (jurusan != null) _users[index]['jurusan'] = jurusan;
  if (profession != null) _users[index]['profession'] = profession;
  if (bio != null) _users[index]['bio'] = bio;
  await _saveUsers();
}

void saveRegisteredStudentDetails(String username, String nim, String jurusan) {
  final index = _users.indexWhere((user) => user['username'] == username);
  if (index < 0) return;
  _users[index]['nim'] = nim;
  _users[index]['jurusan'] = jurusan;
  _saveUsers();
}

bool loginUser(String username, String password) {
  for (var user in _users) {
    if (user['username'] == username && user['password'] == password) {
      // Set session data setelah login berhasil
      UserSession.instance.login(
        username,
        user['fullName']!,
        userId: username,
        nim: user['nim'] ?? '',
        jurusan: user['jurusan'] ?? '',
      );
      UserSession.instance.updateProfile(
        email: user['email'] ?? '',
        handle: user['handle'] ?? '@$username',
        location: user['location'] ?? '',
        bio: user['bio'] ?? '',
      );
      UserSession.instance.setProfession(user['profession'] ?? '');
      return true;
    }
  }
  return false;
}

// Function to get user data by username
Map<String, String>? getUserData(String username) {
  for (var user in _users) {
    if (user['username'] == username) {
      return user;
    }
  }
  return null;
}
