import 'dart:convert';
import 'dart:math';

import '../models/user_profile.dart';

class AuthService {
  static const String _usersKey = 'lets_know_ai_users_v1';
  static const String _currentUserMobileKey = 'lets_know_ai_current_mobile_v1';

  static final Map<String, String> _memoryStorage = {};

  String normalizeMobile(String raw) {
    return raw.replaceAll(RegExp(r'[^0-9]'), '');
  }

  String? _readStorage(String key) {
    return _memoryStorage[key];
  }

  void _writeStorage(String key, String value) {
    _memoryStorage[key] = value;
  }

  void _removeStorage(String key) {
    _memoryStorage.remove(key);
  }

  List<UserProfile> getAllUsers() {
    final raw = _readStorage(_usersKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => UserProfile.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void _saveAllUsers(List<UserProfile> users) {
    _writeStorage(_usersKey, jsonEncode(users.map((u) => u.toJson()).toList()));
  }

  UserProfile? getCurrentUser() {
    final activeMobile = normalizeMobile(_readStorage(_currentUserMobileKey) ?? '');
    if (activeMobile.isEmpty) return null;
    final users = getAllUsers();
    for (final u in users) {
      if (normalizeMobile(u.mobileNumber) == activeMobile) {
        return u;
      }
    }
    return null;
  }

  void setCurrentUserMobile(String mobileNumber) {
    _writeStorage(_currentUserMobileKey, normalizeMobile(mobileNumber));
  }

  void logout() {
    _removeStorage(_currentUserMobileKey);
  }

  UserProfile registerUser({
    required String fullName,
    required String mobileNumber,
    required String dateOfBirth,
    required String email,
    required String password,
  }) {
    final cleanMobile = normalizeMobile(mobileNumber);
    if (cleanMobile.length < 10) {
      throw Exception('Enter a valid 10-digit mobile number.');
    }

    final users = getAllUsers();
    final alreadyExists =
        users.any((u) => normalizeMobile(u.mobileNumber) == cleanMobile);
    if (alreadyExists) {
      throw Exception('An account with mobile number $cleanMobile already exists.');
    }

    final now = DateTime.now();
    final created =
        '${now.day}/${now.month}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final newUser = UserProfile(
      fullName: fullName.trim(),
      mobileNumber: cleanMobile,
      dateOfBirth: dateOfBirth.trim(),
      email: email.trim(),
      password: password,
      preferredLanguage: 'auto',
      createdAt: created,
    );

    users.add(newUser);
    _saveAllUsers(users);
    setCurrentUserMobile(cleanMobile);
    return newUser;
  }

  UserProfile loginWithMobile({
    required String mobileNumber,
    required String password,
  }) {
    final cleanMobile = normalizeMobile(mobileNumber);
    if (cleanMobile.isEmpty || password.isEmpty) {
      throw Exception('Please enter both Mobile Number / User ID and Password.');
    }

    final users = getAllUsers();
    for (final u in users) {
      if (normalizeMobile(u.mobileNumber) == cleanMobile) {
        if (u.password == password) {
          setCurrentUserMobile(cleanMobile);
          return u;
        }
        throw Exception('Incorrect password. Please try again or use Forgot Password.');
      }
    }

    throw Exception('No profile found for this Mobile Number. Please register first.');
  }

  String generateOtpForMobile(String mobileNumber) {
    final cleanMobile = normalizeMobile(mobileNumber);
    final users = getAllUsers();
    final exists =
        users.any((u) => normalizeMobile(u.mobileNumber) == cleanMobile);
    if (!exists) {
      throw Exception('No account registered with mobile number $cleanMobile.');
    }

    final rng = Random.secure();
    final code = 100000 + rng.nextInt(900000);
    return code.toString();
  }

  void resetPassword({
    required String mobileNumber,
    required String newPassword,
  }) {
    final cleanMobile = normalizeMobile(mobileNumber);
    final users = getAllUsers();
    var updated = false;

    final nextUsers = users.map((u) {
      if (normalizeMobile(u.mobileNumber) == cleanMobile) {
        updated = true;
        return u.copyWith(password: newPassword);
      }
      return u;
    }).toList();

    if (!updated) {
      throw Exception('Mobile number not found.');
    }
    _saveAllUsers(nextUsers);
  }

  UserProfile updateProfile(UserProfile updatedProfile) {
    final cleanMobile = normalizeMobile(updatedProfile.mobileNumber);
    final users = getAllUsers();
    final nextUsers = users.map((u) {
      if (normalizeMobile(u.mobileNumber) == cleanMobile) {
        return updatedProfile.copyWith(mobileNumber: cleanMobile);
      }
      return u;
    }).toList();

    _saveAllUsers(nextUsers);
    return updatedProfile.copyWith(mobileNumber: cleanMobile);
  }
}