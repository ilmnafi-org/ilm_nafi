/// Central API configuration.
///
/// The production API is the Ilm Nafi Cloudflare Worker. The value can be
/// overridden per build with:
///   flutter run --dart-define=API_BASE_URL=http://localhost:8787
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.ilm-naafi.com',
  );

  /// Public web origin used for terms, privacy and support links.
  static const String webUrl = 'https://ilm-naafi.com';

  static const Duration requestTimeout = Duration(seconds: 25);
}
