import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  AppConfig._({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.port,
    required this.backendBaseUrl,
  });

  final String supabaseUrl;
  final String supabaseAnonKey;
  final int port;
  final String? backendBaseUrl;

  static AppConfig? _instance;

  static Future<AppConfig> load() async {
    if (_instance != null) {
      return _instance!;
    }

    await dotenv.load(fileName: '.env');

    final url = _normalizeUrl(dotenv.env['SUPABASE_URL']);
    final anonKey = (dotenv.env['SUPABASE_ANON_KEY'] ?? '').trim();
    final portValue = int.tryParse(dotenv.env['PORT'] ?? '3000') ?? 3000;
    final backendBaseUrl = _normalizeUrl(dotenv.env['DESKDINE_BACKEND_URL']);

    if (url.isEmpty || anonKey.isEmpty) {
      throw StateError('Missing SUPABASE_URL or SUPABASE_ANON_KEY in .env');
    }

    final urlUri = Uri.tryParse(url);
    if (urlUri == null || !urlUri.hasScheme || urlUri.host.isEmpty) {
      throw StateError('SUPABASE_URL must be a valid absolute URL.');
    }
    if (urlUri.scheme != 'https') {
      throw StateError('SUPABASE_URL must use https.');
    }

    if (_isServerOnlySupabaseKey(anonKey)) {
      throw StateError(
        'SUPABASE_ANON_KEY must be a public anon/publishable key, not a service-role or secret key.',
      );
    }

    _instance = AppConfig._(
      supabaseUrl: url,
      supabaseAnonKey: anonKey,
      port: portValue,
      backendBaseUrl: backendBaseUrl.isEmpty ? null : backendBaseUrl,
    );
    return _instance!;
  }

  static AppConfig get instance {
    final config = _instance;
    if (config == null) {
      throw StateError('AppConfig.load() must be called before use.');
    }
    return config;
  }

  String? resolveLocalUploadUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return null;
    }

    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }

    if (!imagePath.startsWith('/')) {
      return null;
    }

    final configuredBackendBaseUrl = backendBaseUrl;
    if (configuredBackendBaseUrl != null) {
      final baseUrl = configuredBackendBaseUrl;
      return '$baseUrl$imagePath';
    }

    final host = kIsWeb
        ? (Uri.base.host.isNotEmpty ? Uri.base.host : 'localhost')
        : defaultTargetPlatform == TargetPlatform.android
            ? '10.0.2.2'
            : 'localhost';
    final scheme = kIsWeb && Uri.base.scheme.isNotEmpty ? Uri.base.scheme : 'http';
    return '$scheme://$host:$port$imagePath';
  }

  static String _normalizeUrl(String? value) {
    return (value ?? '').trim().replaceFirst(RegExp(r'\/+$'), '');
  }

  static bool _isServerOnlySupabaseKey(String key) {
    if (key.startsWith('sb_secret_')) {
      return true;
    }

    final parts = key.split('.');
    if (parts.length != 3) {
      return false;
    }

    try {
      final normalizedPayload = base64Url.normalize(parts[1]);
      final payload = String.fromCharCodes(
        base64Url.decode(normalizedPayload),
      );
      return payload.contains('"role":"service_role"');
    } catch (_) {
      return false;
    }
  }
}
