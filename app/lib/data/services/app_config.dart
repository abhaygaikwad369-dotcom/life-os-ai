import 'package:flutter/foundation.dart';

/// Centralized environment-aware backend URL configuration.
///
/// Production Android APK / Web builds MUST supply an HTTPS URL via:
///   --dart-define=API_BASE_URL=https://your-backend.example
/// Release builds never silently fall back to localhost.
class AppConfig {
  static const String _definedApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get defaultApiBaseUrl {
    final trimmed = _definedApiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isNotEmpty) return trimmed;
    return kReleaseMode ? '' : 'http://localhost:8080';
  }
}
