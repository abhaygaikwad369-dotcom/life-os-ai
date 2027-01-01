import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/entities.dart';
import 'app_config.dart';

/// Persistent device storage backed by SharedPreferences (works on Android, Web, iOS).
/// Stores per-user data isolated under user-specific keys.
/// NOTE: For production multi-user cloud security, connect the Node.js + PostgreSQL backend.
class StorageService {
  static const _sessionKey = 'lifeos_active_session_v1';
  static const _localUsersKey = 'lifeos_local_users_v1';
  static const _apiUrlKey = 'lifeos_api_base_url_v1';

  String _dataKey(String userId) => 'lifeos_data_v1_$userId';

  Future<String> getApiBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(_apiUrlKey)) {
      return prefs.getString(_apiUrlKey)?.trim() ?? '';
    }
    return AppConfig.defaultApiBaseUrl;
  }

  Future<void> setApiBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiUrlKey, url.trim().replaceAll(RegExp(r'/+$'), ''));
  }

  Future<void> saveActiveSession({
    required UserProfile user,
    String? accessToken,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode({
      'user': user.toJson(),
      'accessToken': accessToken,
    });
    await prefs.setString(_sessionKey, payload);
  }

  Future<({UserProfile user, String? accessToken})?> loadActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final userMap = Map<String, dynamic>.from(map['user'] as Map);
      return (
        user: UserProfile.fromJson(userMap),
        accessToken: map['accessToken'] as String?,
      );
    } on FormatException catch (e) {
      debugPrint('StorageService: corrupt session JSON ignored: ${e.message}');
      return null;
    } on TypeError catch (e) {
      debugPrint('StorageService: invalid session structure ignored: $e');
      return null;
    }
  }

  Future<void> clearActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<LifeOsData> loadUserData(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_dataKey(userId));
    if (raw == null || raw.isEmpty) return const LifeOsData();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return LifeOsData.fromJson(map);
    } on FormatException catch (e) {
      debugPrint('StorageService: corrupt workspace JSON for user=$userId: ${e.message}');
      return const LifeOsData();
    } on TypeError catch (e) {
      debugPrint('StorageService: invalid workspace structure for user=$userId: $e');
      return const LifeOsData();
    }
  }

  Future<void> saveUserData(String userId, LifeOsData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dataKey(userId), jsonEncode(data.toJson()));
  }

  Future<void> deleteUserData(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_dataKey(userId));
  }

  // Salted iterated HMAC-SHA256 hashing for local offline-only accounts.
  // Never stores plaintext passwords.
  String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64Url.encode(bytes);
  }

  String _hashPassword(String password, String salt) {
    List<int> digest = utf8.encode('$salt:$password');
    final key = utf8.encode(salt);
    for (var i = 0; i < 4000; i++) {
      digest = Hmac(sha256, key).convert(digest).bytes;
    }
    return base64Url.encode(digest);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<Map<String, dynamic>> _loadLocalUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localUsersKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } on FormatException catch (e) {
      debugPrint('StorageService: corrupt local user registry ignored: ${e.message}');
      return {};
    } on TypeError catch (e) {
      debugPrint('StorageService: invalid local user registry structure ignored: $e');
      return {};
    }
  }

  Future<void> _saveLocalUsers(Map<String, dynamic> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localUsersKey, jsonEncode(users));
  }

  Future<UserProfile> registerLocalAccount({
    required String id,
    required String name,
    required String email,
    required String password,
  }) async {
    final normEmail = email.trim().toLowerCase();
    final users = await _loadLocalUsers();
    if (users.containsKey(normEmail)) {
      throw StateError('An account with this email already exists on this device.');
    }
    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final profile = UserProfile(
      id: id,
      name: name.trim(),
      email: normEmail,
      createdAt: DateTime.now(),
    );
    users[normEmail] = {
      'salt': salt,
      'hash': hash,
      'profile': profile.toJson(),
    };
    await _saveLocalUsers(users);
    return profile;
  }

  Future<UserProfile> loginLocalAccount({
    required String email,
    required String password,
  }) async {
    final normEmail = email.trim().toLowerCase();
    final users = await _loadLocalUsers();
    final entry = users[normEmail];
    if (entry is! Map) {
      throw StateError('No local account found for that email.');
    }
    final salt = entry['salt'] as String;
    final storedHash = entry['hash'] as String;
    final candidate = _hashPassword(password, salt);
    if (!_constantTimeEquals(storedHash, candidate)) {
      throw StateError('Incorrect email or password.');
    }
    final profileMap = Map<String, dynamic>.from(entry['profile'] as Map);
    return UserProfile.fromJson(profileMap);
  }

  Future<void> updateLocalProfile(UserProfile profile) async {
    final users = await _loadLocalUsers();
    final normEmail = profile.email.trim().toLowerCase();
    if (users[normEmail] is Map) {
      final entry = Map<String, dynamic>.from(users[normEmail] as Map);
      entry['profile'] = profile.toJson();
      users[normEmail] = entry;
      await _saveLocalUsers(users);
    }
  }

  Future<void> deleteLocalAccount(UserProfile profile) async {
    final users = await _loadLocalUsers();
    users.remove(profile.email.trim().toLowerCase());
    await _saveLocalUsers(users);
    await deleteUserData(profile.id);
    await clearActiveSession();
  }
}
