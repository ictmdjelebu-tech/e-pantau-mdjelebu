// API Client - talks to the e-PANTAU Google Apps Script web app.
//
// Every call is a POST of {"action", "token", "params", "requestId"} as text/plain (avoids a
// CORS preflight on web). Apps Script answers with a 302 redirect to the real response;
// browsers must follow it automatically, on mobile we follow it ourselves.
//
// Weak signal in the field: a call that fails to reach the server (no connection, timeout,
// HTTP 429/5xx) is retried up to 3 times with growing waits. Every attempt carries the same
// requestId, so the server answers a repeated write from its cache instead of saving it twice.

import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class ApiException implements Exception {
  final String message;
  final String? code;

  ApiException(this.message, {this.code});

  bool get isAuthError => code == 'AUTH';

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const _tokenKey = 'epantau_token';
  static const _urlKey = 'epantau_api_url';

  http.Client _http = http.Client();
  String? _token;
  String? _urlOverride;

  /// Called when the server says the session is no longer valid.
  VoidCallback? onUnauthorized;

  String? get token => _token;
  String get baseUrl => (_urlOverride?.isNotEmpty ?? false) ? _urlOverride! : AppConfig.apiUrl;
  bool get isConfigured => baseUrl.isNotEmpty;

  @visibleForTesting
  set httpClient(http.Client client) => _http = client;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    _urlOverride = prefs.getString(_urlKey);
  }

  Future<void> setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token);
    }
  }

  /// Lets an admin point the app at the web app URL from the login screen
  /// when it was not compiled in with --dart-define.
  Future<void> setBaseUrl(String url) async {
    _urlOverride = url.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, _urlOverride!);
  }

  static const int maxAttempts = 3;
  static final Random _random = Random.secure();

  /// Wait before attempt number [attempt] + 1: 1 s, 2 s, 4 s ... plus up to 30% jitter,
  /// so many phones coming back online do not all retry at the same moment.
  static Duration defaultRetryDelay(int attempt) {
    final base = 1000 * (1 << (attempt - 1));
    return Duration(milliseconds: base + _random.nextInt(base * 3 ~/ 10 + 1));
  }

  @visibleForTesting
  Duration Function(int attempt) retryDelay = defaultRetryDelay;

  static String newRequestId() =>
      List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  static bool _isRetryableStatus(int code) => code == 429 || code >= 500;

  Future<dynamic> call(String action, [Map<String, dynamic>? params]) async {
    if (!isConfigured) {
      throw ApiException('URL pelayan e-PANTAU belum ditetapkan.');
    }
    final body = jsonEncode({
      'action': action,
      'token': _token,
      'params': params ?? <String, dynamic>{},
      'requestId': newRequestId(), // same id on every retry of this call
    });

    late http.Response response;
    for (var attempt = 1;; attempt++) {
      try {
        response = await _post(Uri.parse(baseUrl), body).timeout(const Duration(seconds: 60));
        if (_isRetryableStatus(response.statusCode) && attempt < maxAttempts) {
          await Future<void>.delayed(retryDelay(attempt));
          continue;
        }
        break;
      } on ApiException {
        rethrow;
      } catch (e) {
        debugPrint('ApiClient $action attempt $attempt failed: $e');
        if (attempt < maxAttempts) {
          await Future<void>.delayed(retryDelay(attempt));
          continue;
        }
        // In a browser, a sign-in redirect is blocked by CORS and looks like a network error.
        throw ApiException(kIsWeb
            ? 'Tiada sambungan ke pelayan. Semak internet anda, dan pastikan aplikasi web Apps Script '
                'diterbitkan dengan "Who has access: Anyone".'
            : 'Tiada sambungan ke pelayan. Sila semak internet anda.');
      }
    }

    if (response.statusCode != 200) {
      throw ApiException('Ralat pelayan (${response.statusCode}). Sila cuba lagi.');
    }

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
          'Respons pelayan tidak sah. Pastikan aplikasi web Apps Script diterbitkan dengan akses "Anyone".');
    }

    if (decoded['ok'] == true) return decoded['data'];

    final error = ApiException(
      decoded['error']?.toString() ?? 'Ralat tidak diketahui.',
      code: decoded['code']?.toString(),
    );
    if (error.isAuthError) {
      await setToken(null);
      onUnauthorized?.call();
    }
    throw error;
  }

  Future<http.Response> _post(Uri uri, String body) async {
    final request = http.Request('POST', uri)
      ..headers['Content-Type'] = 'text/plain;charset=utf-8'
      ..body = body
      // The browser client turns followRedirects=false into fetch(redirect: 'error'),
      // which cancels Apps Script's normal redirect. Let the browser follow it.
      ..followRedirects = kIsWeb;
    var response = await http.Response.fromStream(await _http.send(request));
    for (var hops = 0; _isRedirect(response); hops++) {
      final location = response.headers['location'];
      if (location == null || hops >= 5) {
        throw ApiException('Pelayan memberi lencongan yang tidak sah.');
      }
      final next = uri.resolve(location);
      if (_isGoogleSignIn(next)) throw _signInRequired();
      final get = http.Request('GET', next)..followRedirects = false;
      response = await http.Response.fromStream(await _http.send(get));
    }
    if (response.statusCode == 401 || response.statusCode == 403) throw _signInRequired();
    return response;
  }

  static bool _isRedirect(http.Response r) => r.statusCode >= 300 && r.statusCode < 400;

  // A web app deployed with access "Only myself" / "Anyone with Google account"
  // answers every request with a redirect to the Google sign-in page.
  static bool _isGoogleSignIn(Uri uri) =>
      uri.host == 'accounts.google.com' || uri.path.contains('ServiceLogin');

  static ApiException _signInRequired() => ApiException(
      'Pelayan meminta log masuk Google. Dalam Apps Script, buka Deploy > Manage deployments, '
      'tetapkan "Who has access" kepada "Anyone", pilih New version dan Deploy semula.',
      code: 'ACCESS');
}

/// Convenience for list endpoints.
List<T> mapList<T>(dynamic data, T Function(Map<String, dynamic>) fromJson) {
  if (data is! List) return <T>[];
  return data.map((e) => fromJson(Map<String, dynamic>.from(e as Map))).toList();
}
