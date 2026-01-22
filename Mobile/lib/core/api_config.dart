import 'package:flutter/foundation.dart';

/// Single place to configure the backend URL.
///
/// ✅ Web (Chrome):  http://127.0.0.1:8000
/// ✅ Android emulator: http://10.0.2.2:8000
/// ✅ Real device: use your PC IP, e.g. http://192.168.1.20:8000
///
/// Tip: you can override at build time:
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000
class ApiConfig {
  static const String _defaultWeb = 'http://127.0.0.1:8000';
  static const String _defaultAndroidEmu = 'http://10.0.2.2:8000';

  static String get baseHost {
    const override = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    if (override.isNotEmpty) return override;
    return kIsWeb ? _defaultWeb : _defaultAndroidEmu;
  }

  static String get baseUrl => '$baseHost/api';

  static Uri uri(String path, [Map<String, dynamic>? query]) {
    final p = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$p').replace(
      queryParameters: query?.map((k, v) => MapEntry(k, v.toString())),
    );
  }
}
