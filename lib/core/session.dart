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
class SessionController extends ChangeNotifier {
  SessionController._();

  static final SessionController instance = SessionController._();

  final ApiClient _api = ApiClient.instance;

  SessionStatus _status = SessionStatus.checking;
  User? _user;
  UserSettings _settings = const UserSettings();
  String? _bootstrapError;

  SessionStatus get status => _status;
  User? get user => _user;
  UserSettings get settings => _settings;
  String? get bootstrapError => _bootstrapError;
  bool get isSignedIn => _status == SessionStatus.signedIn;
  bool get needsEmailVerification => _user != null && !_user!.emailVerified;

  /// Restores a stored session on launch. Safe to call more than once.
  Future<void> bootstrap() async {
    _api.onSessionExpired = _handleExpired;
    _status = SessionStatus.checking;
    notifyListeners();

    final stored = await _api.tokens.read();
    if (stored == null) {
      _status = SessionStatus.signedOut;
      notifyListeners();
      return;
    }

    try {
      final data = await _api.get('/auth/me');
      _user = User.fromJson(data);
      await _loadSettings();
      _status = SessionStatus.signedIn;
      _bootstrapError = null;
    } on ApiException catch (error) {
      if (error.isNetwork) {
        // Keep the stored session and let the user retry rather than forcing a
        // sign-out because the network was briefly unavailable.
        _bootstrapError = error.friendlyMessage;
        _status = SessionStatus.signedOut;
      } else {
        await _clearLocalSession();
        _status = SessionStatus.signedOut;
      }
    } catch (_) {
      await _clearLocalSession();
      _status = SessionStatus.signedOut;
    }
    notifyListeners();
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
    _user = result.user;
    _status = SessionStatus.signedIn;
    notifyListeners();
    await _loadSettings();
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
  }

  Future<void> updateProfile({required String name, String? bio}) async {
    final data = await _api.put('/user/profile', body: {
      'name': name.trim(),
      if (bio != null) 'bio': bio.trim(),
    });
    _user = User.fromJson(data);
    notifyListeners();
  }

  Future<void> _loadSettings() async {
    try {
      final data = await _api.get('/user/settings');
      _settings = UserSettings.fromJson(data);
    } catch (_) {
      _settings = const UserSettings();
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
  }

  Future<void> signOut() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {
      // Never block sign-out on a network failure.
    }
    await _clearLocalSession();
    _status = SessionStatus.signedOut;
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await _api.delete('/auth/delete-account');
    await _clearLocalSession();
    _status = SessionStatus.signedOut;
    notifyListeners();
  }

  Future<List<AccountSession>> sessions() async {
    final data = await _api.get('/auth/sessions');
    return List<dynamic>.from(data as List? ?? const [])
        .map(AccountSession.fromJson)
        .toList();
  }

  Future<void> _clearLocalSession() async {
    await _api.tokens.clear();
    _user = null;
    _settings = const UserSettings();
  }

  void _handleExpired() {
    if (_status == SessionStatus.signedOut) return;
    _status = SessionStatus.signedOut;
    _user = null;
    _settings = const UserSettings();
    notifyListeners();
  }
}
