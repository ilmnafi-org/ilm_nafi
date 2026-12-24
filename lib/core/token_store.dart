import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
  });

  final String accessToken;
  final String refreshToken;
  final int expiresIn;

  factory AuthTokens.fromJson(Map<String, dynamic> json) => AuthTokens(
        accessToken: json['access_token'] as String? ?? '',
        refreshToken: json['refresh_token'] as String? ?? '',
        expiresIn: (json['expires_in'] as num?)?.toInt() ?? 900,
      );
}

/// Persists the session tokens in the platform secure enclave
/// (Keychain on iOS, EncryptedSharedPreferences/Keystore on Android).
class TokenStore {
  TokenStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _accessKey = 'ilm_nafi_access_token';
  static const _refreshKey = 'ilm_nafi_refresh_token';
  static const _expiryKey = 'ilm_nafi_access_expiry';
  static const _timeout = Duration(seconds: 3);

  /// Storage access must never block app startup, so every call is bounded and
  /// failures degrade to "no stored session".
  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key).timeout(_timeout);
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value).timeout(_timeout);
    } catch (_) {
      // Persisting is best-effort; the in-memory session still works.
    }
  }

  Future<void> _delete(String key) async {
    try {
      await _storage.delete(key: key).timeout(_timeout);
    } catch (_) {
      // Nothing to clear if storage is unavailable.
    }
  }

  Future<AuthTokens?> read() async {
    final access = await _read(_accessKey);
    final refresh = await _read(_refreshKey);
    if (access == null || access.isEmpty || refresh == null || refresh.isEmpty) {
      return null;
    }
    final expiry = int.tryParse(await _read(_expiryKey) ?? '');
    final secondsLeft = expiry == null
        ? 0
        : expiry - DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return AuthTokens(
      accessToken: access,
      refreshToken: refresh,
      expiresIn: secondsLeft > 0 ? secondsLeft : 0,
    );
  }

  Future<String?> readAccessToken() => _read(_accessKey);

  Future<String?> readRefreshToken() => _read(_refreshKey);

  Future<void> save(AuthTokens tokens) async {
    await _write(_accessKey, tokens.accessToken);
    await _write(_refreshKey, tokens.refreshToken);
    final expiry =
        DateTime.now().millisecondsSinceEpoch ~/ 1000 + tokens.expiresIn;
    await _write(_expiryKey, '$expiry');
  }

  Future<void> clear() async {
    await _delete(_accessKey);
    await _delete(_refreshKey);
    await _delete(_expiryKey);
  }
}
