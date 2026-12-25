import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';
import 'token_store.dart';

/// Thin HTTP client for the Ilm Nafi API.
///
/// Responsibilities:
///  * builds requests against [ApiConfig.baseUrl]
///  * attaches `Authorization: Bearer <access_token>`
///  * unwraps the `{success, data|error}` envelope
///  * refreshes an expired access token exactly once (single-flight) and
///    replays the original request
///  * reports an unrecoverable session to [onSessionExpired]
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  final TokenStore tokens = TokenStore();
  final http.Client _client = http.Client();

  /// Invoked when the refresh token is rejected or missing; the app should
  /// return to the sign-in screen.
  void Function()? onSessionExpired;

  Future<AuthTokens?>? _refreshInFlight;

  @visibleForTesting
  void resetForTesting() {
    _refreshInFlight = null;
    onSessionExpired = null;
    // ignore: invalid_use_of_visible_for_testing_member
    tokens.resetForTesting();
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    bool auth = true,
  }) =>
      _send('GET', path, query: query, auth: auth);

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
  }) =>
      _send('POST', path, body: body, query: query, auth: auth);

  Future<dynamic> put(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
  }) =>
      _send('PUT', path, body: body, query: query, auth: auth);

  Future<dynamic> delete(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
  }) =>
      _send('DELETE', path, body: body, query: query, auth: auth);

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
    bool allowRefresh = true,
  }) async {
    final uri = _uri(path, query);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };

    if (auth) {
      final access = await tokens.readAccessToken();
      if (access == null || access.isEmpty) {
        if (tokens.storageFailed) {
          // The device storage channel failed rather than the session being
          // missing; treat as a transient error instead of signing out.
          throw ApiException.network('Your saved session could not be read. Please try again.');
        }
        onSessionExpired?.call();
        throw const ApiException(
          statusCode: 401,
          code: 'MISSING_TOKEN',
          message: 'Sign in to continue.',
        );
      }
      headers['Authorization'] = 'Bearer $access';
    }

    http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed =
          await _client.send(request).timeout(ApiConfig.requestTimeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException.network('The request timed out. Please try again.');
    } catch (_) {
      throw ApiException.network();
    }

    if (response.statusCode == 401 && auth && allowRefresh) {
      final refreshed = await _refresh();
      if (refreshed) {
        return _send(method, path,
            body: body, query: query, auth: true, allowRefresh: false);
      }
      onSessionExpired?.call();
      throw _parseError(response);
    }

    if (response.statusCode >= 400) {
      throw _parseError(response);
    }

    if (response.body.isEmpty) return null;

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      return response.body;
    }

    if (decoded is Map<String, dynamic> && decoded.containsKey('success')) {
      if (decoded['success'] == false) {
        throw _errorFromEnvelope(decoded, response.statusCode);
      }
      return decoded['data'];
    }
    return decoded;
  }

  Uri _uri(String path, Map<String, dynamic>? query) {
    final base = Uri.parse(ApiConfig.baseUrl);
    final full = '$base$path';
    final uri = Uri.parse(full);
    if (query == null || query.isEmpty) return uri;
    final cleaned = <String, String>{};
    query.forEach((key, value) {
      if (value == null) return;
      if (value is String && value.isEmpty) return;
      cleaned[key] = '$value';
    });
    return uri.replace(queryParameters: {...uri.queryParameters, ...cleaned});
  }

  ApiException _parseError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return _errorFromEnvelope(decoded, response.statusCode);
      }
    } catch (_) {
      // fall through to a generic error
    }
    return ApiException(
      statusCode: response.statusCode,
      code: 'HTTP_${response.statusCode}',
      message: 'The server could not complete that request.',
    );
  }

  ApiException _errorFromEnvelope(
      Map<String, dynamic> decoded, int statusCode) {
    final error = decoded['error'];
    if (error is Map<String, dynamic>) {
      return ApiException(
        statusCode: statusCode,
        code: error['code'] as String? ?? 'UNKNOWN',
        message: error['message'] as String? ?? '',
      );
    }
    return ApiException(
      statusCode: statusCode,
      code: 'UNKNOWN',
      message: 'Something went wrong. Please try again.',
    );
  }

  /// Refreshes the access token, sharing a single in-flight refresh between
  /// concurrent callers so a burst of 401s never rotates the session twice.
  Future<bool> _refresh() {
    final pending = _refreshInFlight;
    if (pending != null) return pending.then((value) => value != null);

    final future = _performRefresh();
    _refreshInFlight = future;
    return future
        .then((value) => value != null)
        .whenComplete(() => _refreshInFlight = null);
  }

  Future<AuthTokens?> _performRefresh() async {
    final refreshToken = await tokens.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return null;
    try {
      final data = await _send(
        'POST',
        '/auth/refresh',
        body: {'refresh_token': refreshToken},
        auth: false,
        allowRefresh: false,
      );
      if (data is! Map<String, dynamic>) return null;
      final fresh = AuthTokens.fromJson(data);
      if (fresh.accessToken.isEmpty) return null;
      await tokens.save(fresh);
      return fresh;
    } on ApiException catch (error) {
      if (error.isAuthFailure || error.statusCode == 400 || error.statusCode == 401) {
        await tokens.clear();
        return null;
      }
      rethrow;
    } catch (_) {
      return null;
    }
  }
}
