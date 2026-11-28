import 'package:flutter/foundation.dart';

class ApiConfig {
  /// Override when the API runs on another computer or a physical device with:
  /// `--dart-define=API_BASE_URL=http://<computer-ip>:8080/api`
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue:'https://crisantemos.onrender.com'
  );

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (kIsWeb) return 'http://crisantemos.onreder.com/api';

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'http://10.0.2.2:8080/api',
      _ => 'http://crisantemos.onreder.com/api',
    };
  }
}
