import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../domain/models/entities.dart';
import 'app_config.dart';

class ApiException implements Exception {
  const ApiException(this.code, this.message, {this.statusCode});
  final String code;
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AiStatusResult {
  const AiStatusResult({
    required this.configured,
    required this.verified,
    required this.state,
    required this.provider,
    required this.model,
    required this.message,
  });

  final bool configured;
  final bool verified;
  /// unconfigured | configured_unverified | verified | error
  final String state;
  final String provider;
  final String model;
  final String message;
}

class ApiClient {
  ApiClient({http.Client? httpClient})
      : _http = httpClient ?? http.Client(),
        baseUrl = AppConfig.defaultApiBaseUrl;

  final http.Client _http;
  String baseUrl;
  String? accessToken;

  bool get isBackendConfigured => baseUrl.trim().isNotEmpty;
  bool get hasAuthToken => accessToken != null && accessToken!.isNotEmpty;

  Map<String, String> _headers() => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (hasAuthToken) 'Authorization': 'Bearer $accessToken',
  };

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    if (!isBackendConfigured) {
      throw const ApiException(
        'BACKEND_NOT_CONFIGURED',
        'No backend API URL is configured yet. Tap "Set Server URL" in AI Assistant or Profile > Privacy, AI & Backend.',
      );
    }
    final uri = Uri.parse('$baseUrl$path');
    late http.Response resp;
    try {
      switch (method) {
        case 'GET':
          resp = await _http.get(uri, headers: _headers()).timeout(timeout);
        case 'POST':
          resp = await _http
              .post(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(timeout);
        case 'PUT':
          resp = await _http
              .put(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(timeout);
        case 'DELETE':
          resp = await _http.delete(uri, headers: _headers()).timeout(timeout);
        default:
          throw ApiException('INVALID_METHOD', 'Unsupported HTTP method $method');
      }
    } on TimeoutException {
      throw const ApiException(
        'TIMEOUT',
        'Request timed out. Verify the backend server is reachable.',
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      debugPrint('ApiClient network error on $method $path: $e');
      throw ApiException(
        'NETWORK_ERROR',
        'Unable to reach backend at $baseUrl. Check connectivity or use Local Device mode.',
      );
    }

    Map<String, dynamic> decoded = {};
    if (resp.body.isNotEmpty) {
      try {
        final raw = jsonDecode(resp.body);
        if (raw is Map<String, dynamic>) decoded = raw;
      } on FormatException catch (e) {
        debugPrint('ApiClient non-JSON response (${resp.statusCode}) on $path: ${e.message}');
      }
    }

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return decoded;
    }

    throw ApiException(
      decoded['code'] as String? ?? 'HTTP_${resp.statusCode}',
      decoded['message'] as String? ??
          decoded['error'] as String? ??
          'Request failed with status ${resp.statusCode}.',
      statusCode: resp.statusCode,
    );
  }

  Future<Map<String, dynamic>> health() => _request('GET', '/api/health');

  Future<({UserProfile user, String token})> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final res = await _request('POST', '/api/auth/register', body: {
      'name': name,
      'email': email,
      'password': password,
    });
    final user = UserProfile.fromJson(Map<String, dynamic>.from(res['user'] as Map));
    return (user: user, token: res['token'] as String);
  }

  Future<({UserProfile user, String token})> login({
    required String email,
    required String password,
  }) async {
    final res = await _request('POST', '/api/auth/login', body: {
      'email': email,
      'password': password,
    });
    final user = UserProfile.fromJson(Map<String, dynamic>.from(res['user'] as Map));
    return (user: user, token: res['token'] as String);
  }

  Future<String?> logout() async {
    try {
      await _request('POST', '/api/auth/logout');
      return null;
    } on ApiException catch (e) {
      debugPrint('ApiClient logout warning (${e.code}): ${e.message}');
      return e.message;
    }
  }

  Future<String> requestPasswordReset(String email) async {
    final res = await _request('POST', '/api/auth/password-reset/request', body: {
      'email': email,
    });
    return res['message'] as String? ??
        'If an account exists, reset instructions have been queued.';
  }

  Future<void> deleteAccount() => _request('DELETE', '/api/account');

  Future<LifeOsData?> fetchWorkspaceState() async {
    final res = await _request('GET', '/api/workspace');
    if (res['data'] is Map) {
      return LifeOsData.fromJson(Map<String, dynamic>.from(res['data'] as Map));
    }
    return null;
  }

  Future<void> saveWorkspaceState(LifeOsData data) async {
    await _request('PUT', '/api/workspace', body: {'data': data.toJson()});
  }

  AiStatusResult _parseAiStatus(Map<String, dynamic> res) => AiStatusResult(
    configured: res['configured'] as bool? ?? false,
    verified: res['verified'] as bool? ?? false,
    state: res['state'] as String? ??
        ((res['configured'] as bool? ?? false) ? 'configured_unverified' : 'unconfigured'),
    provider: res['provider'] as String? ?? 'gemini',
    model: res['model'] as String? ?? 'gemini-2.5-flash',
    message: res['message'] as String? ?? '',
  );

  Future<AiStatusResult> checkAiStatus() async {
    final res = await _request('GET', '/api/ai/health');
    return _parseAiStatus(res);
  }

  Future<AiStatusResult> verifyAiConnection() async {
    final res = await _request('POST', '/api/ai/verify', timeout: const Duration(seconds: 30));
    return _parseAiStatus(res);
  }

  Future<String> sendAiMessage({
    required String prompt,
    required List<Map<String, String>> history,
    required Map<String, dynamic> authorizedContext,
  }) async {
    final res = await _request(
      'POST',
      '/api/ai/chat',
      body: {
        'prompt': prompt,
        'history': history,
        'context': authorizedContext,
      },
      timeout: const Duration(seconds: 30),
    );
    return res['reply'] as String? ?? '';
  }
}
