/// Build-time configuration.
///
/// Override the API base URL at build/run time:
/// `flutter run --dart-define=API_BASE_URL=https://api.example.com/api/v1`
abstract final class AppConfig {
  /// Base URL of the KILLZONE API including the `/api/v1` prefix.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );

  /// Version reported to the API as `app_version` on login.
  static const appVersion = '1.0.0';

  /// Android application id of the player app. A release APK must carry it,
  /// or Android refuses to install it over the existing app.
  static const playerAppId = String.fromEnvironment(
    'PLAYER_APP_ID',
    defaultValue: 'ir.killzone.killzone',
  );

  /// Network timeouts.
  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 30);

  /// Refresh the access token this long before it expires.
  static const refreshSkew = Duration(seconds: 30);

  /// Returns [apiBaseUrl] without a trailing slash.
  static String get normalizedBaseUrl => apiBaseUrl.endsWith('/')
      ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
      : apiBaseUrl;
}
