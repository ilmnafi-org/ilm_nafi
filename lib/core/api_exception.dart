/// A structured error returned by the Ilm Nafi API.
///
/// The API always answers with either `{success: true, data}` or
/// `{success: false, error: {code, message}}`. [code] is the machine-readable
/// identifier, [message] is the server's safe human message.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  factory ApiException.network([String? message]) => ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: message ?? 'Cannot reach Ilm Nafi. Check your connection.',
      );

  final int statusCode;
  final String code;
  final String message;

  bool get isNetwork => statusCode == 0;

  /// True when the session can no longer be recovered and the user must sign in.
  bool get isAuthFailure => const {
        'MISSING_TOKEN',
        'INVALID_TOKEN',
        'INVALID_REFRESH_TOKEN',
        'UNAUTHORIZED',
        'SESSION_EXPIRED',
      }.contains(code);

  bool get isNotFound => code == 'NOT_FOUND' || statusCode == 404;

  /// A user-presentable message for the given error.
  String get friendlyMessage {
    switch (code) {
      case 'INVALID_CREDENTIALS':
        return 'That email and password combination is not correct.';
      case 'EMAIL_ALREADY_EXISTS':
        return 'An account already exists for this email. Try signing in instead.';
      case 'ACCOUNT_DISABLED':
        return 'This account has been disabled. Contact support if you need help.';
      case 'PASSWORD_MISMATCH':
        return 'Passwords do not match.';
      case 'VALIDATION_ERROR':
      case 'INVALID_REQUEST':
      case 'INVALID_SETTING':
        return message;
      case 'RATE_LIMIT_EXCEEDED':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'MODERATION_UNAVAILABLE':
        return 'Content checks are temporarily unavailable. Please try again shortly.';
      case 'NETWORK_ERROR':
        return message;
      case 'INTERNAL_ERROR':
        return 'Something went wrong on our side. Please try again.';
      case 'MISSING_TOKEN':
      case 'INVALID_TOKEN':
      case 'INVALID_REFRESH_TOKEN':
      case 'UNAUTHORIZED':
        return 'Your session has ended. Please sign in again.';
      case 'NOT_FOUND':
        return message.isEmpty ? 'We could not find that content.' : message;
      default:
        return message.isEmpty ? 'Something went wrong. Please try again.' : message;
    }
  }

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}
