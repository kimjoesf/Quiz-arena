// Exceptions with messages that can safely be shown to the user.
class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Unable to connect. Check your internet connection.',
  ]);
}

class NoQuestionsException extends AppException {
  const NoQuestionsException([
    super.message = 'No questions available for this selection. Try another category or fewer questions.',
  ]);
}

class SessionExpiredException extends AppException {
  const SessionExpiredException([
    super.message = 'Your question session expired. Please try again.',
  ]);
}

class RateLimitException extends AppException {
  const RateLimitException([
    super.message = 'Too many requests. Please wait a few seconds.',
  ]);
}

class InvalidResponseException extends AppException {
  const InvalidResponseException([
    super.message = 'The server sent an invalid response.',
  ]);
}

class ServerException extends AppException {
  const ServerException([
    super.message = 'The server is having problems. Please try again later.',
  ]);
}

class AuthException extends AppException {
  const AuthException(super.message);
}
