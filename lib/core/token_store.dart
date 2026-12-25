import 'dart:convert';

import 'package:flutter/foundation.dart';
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
/// (Keychain on iOS, Keystore on Android) and keeps an in-memory copy.
///
/// Android Keystore reads can take over a second on a cold start, so the
/// tokens are read from disk once and served from memory for every request
/// after that. Everything is stored under one key so a save is a single
/// atomic write.
class TokenStore {
  TokenStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _sessionKey = 'ilm_nafi_session_v2';
  static const _profileKey = 'ilm_nafi_profile_cache_v1';

  // Keys used by earlier builds; migrated on first read.
  static const _legacyAccessKey = 'ilm_nafi_access_token';
  static const _legacyRefreshKey = 'ilm_nafi_refresh_token';
  static const _legacyExpiryKey = 'ilm_nafi_access_expiry';

  static const _timeout = Duration(seconds: 10);
  static const _attempts = 3;

  AuthTokens? _cache;
  bool _loaded = false;
  bool _storageFailed = false;
  bool _legacyCleared = false;

  String? _profileJson;
  bool _profileLoaded = false;

  /// True when the last storage call failed (timeout / platform error) rather
  /// than simply finding nothing.
  bool get storageFailed => _storageFailed;

  @visibleForTesting
  void resetForTesting() {
    _cache = null;
    _loaded = false;
    _storageFailed = false;
    _legacyCleared = false;
    _profileJson = null;
    _profileLoaded = false;
  }

  Future<String?> _readRaw(String key) async {
    for (var attempt = 0; attempt < _attempts; attempt++) {
      try {
        final value = await _storage.read(key: key).timeout(_timeout);
        _storageFailed = false;
        return value;
      } catch (_) {
        _storageFailed = true;
        if (attempt + 1 < _attempts) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    }
    return null;
  }

  Future<void> _writeRaw(String key, String value) async {
    for (var attempt = 0; attempt < _attempts; attempt++) {
      try {
        await _storage.write(key: key, value: value).timeout(_timeout);
        _storageFailed = false;
        return;
      } catch (_) {
        _storageFailed = true;
        if (attempt + 1 < _attempts) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    }
  }

  Future<void> _deleteRaw(String key) async {
    try {
      await _storage.delete(key: key).timeout(_timeout);
    } catch (_) {
      // Nothing to clear if storage is unavailable.
    }
  }

  static int get _nowSeconds => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  Future<AuthTokens?> read() async {
    if (_cache != null) return _cache;
    if (_loaded) return null;
    _storageFailed = false;

    final raw = await _readRaw(_sessionKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw);
        if (map is Map<String, dynamic>) {
          final access = map['access_token'] as String? ?? '';
          final refresh = map['refresh_token'] as String? ?? '';
          if (access.isNotEmpty && refresh.isNotEmpty) {
            final expiresAt = (map['expires_at'] as num?)?.toInt();
            final secondsLeft = expiresAt == null ? 0 : expiresAt - _nowSeconds;
            final tokens = AuthTokens(
              accessToken: access,
              refreshToken: refresh,
              expiresIn: secondsLeft > 0 ? secondsLeft : 0,
            );
            _cache = tokens;
            _loaded = true;
            return tokens;
          }
        }
      } catch (_) {
        // Corrupt payload: fall through to legacy keys / signed out.
      }
    }

    // If the platform channel itself failed, don't hammer it with legacy reads;
    // leave the store uncached so a later attempt can retry the disk.
    if (_storageFailed) return null;

    // Migrate tokens written by earlier builds so existing users stay signed in.
    final access = await _readRaw(_legacyAccessKey);
    final refresh = await _readRaw(_legacyRefreshKey);
    if (access != null &&
        access.isNotEmpty &&
        refresh != null &&
        refresh.isNotEmpty) {
      final expiry = int.tryParse(await _readRaw(_legacyExpiryKey) ?? '');
      final secondsLeft = expiry == null ? 0 : expiry - _nowSeconds;
      final tokens = AuthTokens(
        accessToken: access,
        refreshToken: refresh,
        expiresIn: secondsLeft > 0 ? secondsLeft : 0,
      );
      _cache = tokens;
      _loaded = true;
      await save(tokens);
      return tokens;
    }

    // A genuine "no tokens" answer is cacheable; a storage failure is not, so
    // a later retry can try the disk again.
    if (!_storageFailed) _loaded = true;
    return null;
  }

  Future<String?> readAccessToken() async => (await read())?.accessToken;

  Future<String?> readRefreshToken() async => (await read())?.refreshToken;

  Future<void> save(AuthTokens tokens) async {
    _cache = tokens;
    _loaded = true;
    final payload = jsonEncode({
      'access_token': tokens.accessToken,
      'refresh_token': tokens.refreshToken,
      'expires_at': _nowSeconds + tokens.expiresIn,
    });
    await _writeRaw(_sessionKey, payload);
    // Clean up any legacy keys once; avoid extra platform calls on every refresh.
    if (!_legacyCleared) {
      await _deleteRaw(_legacyAccessKey);
      await _deleteRaw(_legacyRefreshKey);
      await _deleteRaw(_legacyExpiryKey);
      _legacyCleared = true;
    }
  }

  Future<void> clear() async {
    _cache = null;
    _loaded = true;
    _profileJson = null;
    _profileLoaded = true;
    await _deleteRaw(_sessionKey);
    await _deleteRaw(_profileKey);
    await _deleteRaw(_legacyAccessKey);
    await _deleteRaw(_legacyRefreshKey);
    await _deleteRaw(_legacyExpiryKey);
    _legacyCleared = true;
  }

  /// Caches the last known user + settings so a relaunch can open straight
  /// into the app before the network responds.
  Future<void> saveProfile(Map<String, dynamic> profile) async {
    final json = jsonEncode(profile);
    _profileJson = json;
    _profileLoaded = true;
    await _writeRaw(_profileKey, json);
  }

  Future<Map<String, dynamic>?> readProfile() async {
    if (!_profileLoaded) {
      final raw = await _readRaw(_profileKey);
      if (_storageFailed && _profileJson == null) return null;
      _profileLoaded = true;
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) _profileJson = raw;
        } catch (_) {
          _profileJson = null;
        }
      }
    }
    final raw = _profileJson;
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
