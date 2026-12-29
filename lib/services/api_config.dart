import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Backend networking configuration supporting Android Emulator,
/// physical Android devices on LAN/USB, and production deployments.
class ApiConfig {
  static const String _prefKeyCustomUrl = 'natureverse_api_base_url';

  /// Compile-time override for staging/production builds:
  /// flutter run --dart-define=NATUREVERSE_API_URL=https://api.example.com
  static const String envBaseUrl = String.fromEnvironment(
    'NATUREVERSE_API_URL',
    defaultValue: '',
  );

  /// Development host machine LAN IP for physical Android devices on the same Wi-Fi.
  static const String devLanBaseUrl = 'http://10.214.1.11:8000';

  /// Standard Android Emulator alias for host machine localhost.
  static const String emulatorBaseUrl = 'http://10.0.2.2:8000';

  /// Localhost / ADB reverse tunnel (`adb reverse tcp:8000 tcp:8000`).
  static const String localhostBaseUrl = 'http://127.0.0.1:8000';

  static String? _cachedWorkingUrl;

  static Future<void> setCustomBaseUrl(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    if (url == null || url.trim().isEmpty) {
      await prefs.remove(_prefKeyCustomUrl);
    } else {
      await prefs.setString(_prefKeyCustomUrl, url.trim().replaceAll(RegExp(r'/+$'), ''));
    }
    _cachedWorkingUrl = null;
  }

  static Future<List<String>> candidateBaseUrls() async {
    final urls = <String>[];

    if (envBaseUrl.trim().isNotEmpty) {
      urls.add(envBaseUrl.trim().replaceAll(RegExp(r'/+$'), ''));
    }

    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_prefKeyCustomUrl);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      urls.add(savedUrl.trim().replaceAll(RegExp(r'/+$'), ''));
    }

    if (Platform.isAndroid) {
      // Emulator host alias, ADB reverse loopback, and host LAN IP for physical devices.
      urls.addAll([
        emulatorBaseUrl,
        localhostBaseUrl,
        devLanBaseUrl,
      ]);
    } else {
      urls.addAll([
        localhostBaseUrl,
        devLanBaseUrl,
      ]);
    }

    // Deduplicate while preserving order
    final seen = <String>{};
    return urls.where((u) => seen.add(u)).toList();
  }

  static Future<String> resolveReachableBaseUrl() async {
    if (_cachedWorkingUrl != null) {
      if (await _probeHealth(_cachedWorkingUrl!)) {
        return _cachedWorkingUrl!;
      }
      _cachedWorkingUrl = null;
    }

    final candidates = await candidateBaseUrls();
    final results = await Future.wait(
      candidates.map((baseUrl) async {
        final ok = await _probeHealth(baseUrl);
        return ok ? baseUrl : null;
      }),
    );

    for (final hit in results) {
      if (hit != null) {
        _cachedWorkingUrl = hit;
        return hit;
      }
    }

    throw SocketException(
      'Unable to reach the NatureVerse AI backend. '
      'Tried: ${candidates.join(', ')}. '
      'Please ensure the Python FastAPI server is running on port 8000.',
    );
  }

  static Future<bool> _probeHealth(String baseUrl) async {
    final client = HttpClient()..connectionTimeout = const Duration(milliseconds: 3000);
    try {
      final uri = Uri.parse('$baseUrl/health');
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(const Duration(milliseconds: 3000));
      await response.drain<void>();
      return response.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}
