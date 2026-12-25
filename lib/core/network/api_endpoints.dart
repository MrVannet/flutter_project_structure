/// Endpoint paths, relative to `ConfigReader.rootApi()`.
class ApiEndPoint {
  static const String login = 'auth/login';
  static const String refreshToken = 'auth/refresh';
  static const String userInfo = 'auth/me';

  /// How long an access token lasts. Sent with login and refresh, so both give
  /// the same lifetime.
  static const int tokenExpiresInMins = 30;
}
