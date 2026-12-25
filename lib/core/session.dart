import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'api_exception.dart';
import 'token_store.dart';
import '../models/models.dart';

enum SessionStatus { checking, signedOut, signedIn }

/// The single source of truth for authentication and the signed-in user.
///
/// Screens observe it with [AnimatedBuilder] / [ListenableBuilder]; the app
/// root swaps between the auth flow and the main shell based on [status].
///
/// The last known user + settings are cached securely so relaunching the app
/// opens straight into the shell and works offline. Only a rejected refresh
/// token or an explicit sign-out clears the stored session.
class SessionController extends ChangeNotifier {
  SessionController._();

  static final SessionController instance = SessionController._();

  final ApiClient _api = ApiClient.instance;

  SessionStatus _status = SessionStatus.checking;
  User? _user;
  UserSettings _settings = const UserSettings();
  String? _bootstrapError;

  /// Bumped whenever the local session is cleared so a background refresh that
  /// started before a sign-out cannot resurrect the old user.
  int _epoch = 0;

  SessionStatus get status => _status;
  User? get user => _user;
  UserSettings get settings => _settings;
  String? get bootstrapError => _bootstrapError;
  bool get isSignedIn => _status == SessionStatus.signedIn;
  bool get needsEmailVerification => _user != null && !_user!.emailVerified;

  @visibleForTesting
  void resetForTesting() {
    _epoch++;
    _status = SessionStatus.checking;
    _user = null;
    _settings = const UserSettings();
    _bootstrapError = null;
    // ignore: invalid_use_of_visible_for_testing_member
    _api.resetForTesting();
  }

  /// Restores a stored session on launch. Safe to call more than once.
  Future<void> bootstrap() async {
    _api.onSessionExpired = _handleExpired;
    final epoch = ++_epoch;
    _status = SessionStatus.checking;
    _bootstrapError = null;
    notifyListeners();

    final stored = await _api.tokens.read();
    if (epoch != _epoch) return;
    if (stored == null) {
      final storageProblem = _api.tokens.storageFailed;
      _status = SessionStatus.signedOut;
      _bootstrapError = storageProblem
          ? 'Your saved session could not be read. Please try again or sign in.'
          : null;
      notifyListeners();
      return;
    }

    // Restore the cached profile immediately so the user sees their shell as
    // soon as the splash finishes, even offline. The network refresh happens in
    // the background and silently updates the user/settings when it succeeds.
    final hasCache = await _restoreCachedProfile();
    if (epoch != _epoch) return;
    if (hasCache) {
      _status = SessionStatus.signedIn;
      _bootstrapError = null;
      notifyListeners();
      unawaited(_refreshCachedSession(epoch));
      return;
    }

    try {
      final data = await _api.get('/auth/me');
      if (epoch != _epoch) return;
      _user = User.fromJson(data);
      await _loadSettings();
      if (epoch != _epoch) return;
      _status = SessionStatus.signedIn;
      _bootstrapError = null;
      notifyListeners();
      await _persistProfile();
    } on ApiException catch (error) {
      if (epoch != _epoch) return;
      if (error.isAuthFailure || error.statusCode == 401 || error.statusCode == 403) {
        await _clearLocalSession();
        _status = SessionStatus.signedOut;
        _bootstrapError = null;
        notifyListeners();
      } else {
        // Keep the stored tokens so a retry / next launch can succeed.
        _status = SessionStatus.signedOut;
        _bootstrapError = error.friendlyMessage;
        notifyListeners();
      }
    } catch (_) {
      if (epoch != _epoch) return;
      _status = SessionStatus.signedOut;
      _bootstrapError = 'Cannot reach Ilm Nafi right now. Check your connection and try again.';
      notifyListeners();
    }
  }

  /// Refreshes the user and settings for an already-restored cached session.
  /// Transient network failures leave the cached session untouched; only a
  /// rejected refresh token signs the user out.
  Future<void> _refreshCachedSession(int epoch) async {
    try {
      final data = await _api.get('/auth/me');
      if (epoch != _epoch) return;
      _user = User.fromJson(data);
      final settingsData = await _api.get('/user/settings');
      if (epoch != _epoch) return;
      _settings = UserSettings.fromJson(settingsData);
      notifyListeners();
      await _persistProfile();
    } on ApiException catch (error) {
      if (epoch != _epoch) return;
      if (error.isAuthFailure || error.statusCode == 401 || error.statusCode == 403) {
        await _clearLocalSession();
        _status = SessionStatus.signedOut;
        _bootstrapError = null;
        notifyListeners();
      }
    } catch (_) {
      // Offline or malformed response: keep the cached profile.
    }
  }

  /// Retries [bootstrap] after a network failure.
  Future<void> retryBootstrap() => bootstrap();

  Future<void> signIn({required String email, required String password}) async {
    final data = await _api.post(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
      auth: false,
    );
    await _acceptAuth(data);
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      '/auth/register',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
      },
      auth: false,
    );
    await _acceptAuth(data);
  }

  Future<void> _acceptAuth(dynamic data) async {
    final result = AuthResult.fromJson(data);
    await _api.tokens.save(AuthTokens(
      accessToken: result.accessToken,
      refreshToken: result.refreshToken,
      expiresIn: result.expiresIn,
    ));
    _epoch++;
    _user = result.user;
    _status = SessionStatus.signedIn;
    _bootstrapError = null;
    notifyListeners();
    // Cache the user before the settings request so a quick relaunch keeps the
    // session even if that request fails.
    await _persistProfile();
    await _loadSettings();
    await _persistProfile();
    notifyListeners();
  }

  Future<void> requestPasswordReset(String email) async {
    await _api.post(
      '/auth/forgot-password',
      body: {'email': email.trim()},
      auth: false,
    );
  }

  Future<void> resendVerification() async {
    final email = _user?.email;
    if (email == null) return;
    await _api.post(
      '/auth/resend-verification',
      body: {'email': email},
      auth: false,
    );
  }

  Future<void> refreshUser() async {
    if (_status != SessionStatus.signedIn) return;
    final data = await _api.get('/auth/me');
    _user = User.fromJson(data);
    notifyListeners();
    await _persistProfile();
  }

  Future<void> updateProfile({required String name, String? bio}) async {
    final data = await _api.put('/user/profile', body: {
      'name': name.trim(),
      if (bio != null) 'bio': bio.trim(),
    });
    _user = User.fromJson(data);
    notifyListeners();
    await _persistProfile();
  }

  Future<void> _loadSettings() async {
    try {
      final data = await _api.get('/user/settings');
      _settings = UserSettings.fromJson(data);
      await _persistProfile();
    } catch (_) {
      // Keep the last known settings (cached or from this session) rather than
      // wiping prayer location and preferences on a transient failure.
    }
  }

  Future<void> reloadSettings() async {
    await _loadSettings();
    notifyListeners();
  }

  /// Merges a patch into the stored settings via `PUT /user/settings`.
  Future<void> updateSettings(Map<String, dynamic> patch) async {
    final data = await _api.put('/user/settings', body: patch);
    _settings = UserSettings.fromJson(data);
    notifyListeners();
    await _persistProfile();
  }

  /// Saves prayer location/calculation settings. The API requires a timezone.
  Future<void> savePrayerSettings({
    required double latitude,
    required double longitude,
    required String timezone,
    required String method,
    required String asr,
    required String highLatitude,
    int elevation = 0,
    int imsakOffset = 0,
    bool alertsEnabled = true,
    int alertsBeforeMinutes = 30,
  }) async {
    final data = await _api.put('/prayer/settings', body: {
      'latitude': latitude,
      'longitude': longitude,
      'timezone': timezone,
      'method': method,
      'asr': asr,
      'highLatitude': highLatitude,
      'elevation': elevation,
      'imsakOffset': imsakOffset,
      'alerts': {
        'enabled': alertsEnabled,
        'beforeMinutes': alertsBeforeMinutes,
      },
    });
    final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
    _settings = _settings.copyWith(
      timezone: (map['timezone'] as String?) ?? timezone,
      prayer: PrayerSettings.fromJson(map['prayer'] ?? map),
    );
    notifyListeners();
    await _persistProfile();
  }

  Future<void> signOut() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {
      // Never block sign-out on a network failure.
    }
    await _clearLocalSession();
    _status = SessionStatus.signedOut;
    _bootstrapError = null;
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await _api.delete('/auth/delete-account');
    await _clearLocalSession();
    _status = SessionStatus.signedOut;
    _bootstrapError = null;
    notifyListeners();
  }

  Future<List<AccountSession>> sessions() async {
    final data = await _api.get('/auth/sessions');
    return List<dynamic>.from(data as List? ?? const [])
        .map(AccountSession.fromJson)
        .toList();
  }

  Future<void> _persistProfile() async {
    final user = _user;
    if (user == null) return;
    try {
      await _api.tokens.saveProfile({
        'user': user.toJson(),
        'settings': _settings.toJson(),
      });
    } catch (_) {
      // Profile caching is best-effort; never fail a request over it.
    }
  }

  Future<bool> _restoreCachedProfile() async {
    final cached = await _api.tokens.readProfile();
    if (cached == null) return false;
    final user = User.fromJson(cached['user']);
    if (user.id.isEmpty && user.email.isEmpty) return false;
    _user = user;
    _settings = UserSettings.fromJson(cached['settings']);
    return true;
  }

  Future<void> _clearLocalSession() async {
    _epoch++;
    await _api.tokens.clear();
    _user = null;
    _settings = const UserSettings();
  }

  void _handleExpired() {
    if (_status == SessionStatus.signedOut) return;
    _epoch++;
    _status = SessionStatus.signedOut;
    _user = null;
    _settings = const UserSettings();
    unawaited(_api.tokens.clear());
    notifyListeners();
  }
}
