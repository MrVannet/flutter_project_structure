/// Endpoint paths, relative to `ConfigReader.rootApi()`.
class ApiEndPoint {
  static const String login = 'auth/login';
  static const String refreshToken = 'auth/refresh';
  static const String userInfo = 'auth/me';
  static const String products = 'products';
  static const String searchProducts = 'products/search';
  static String product(int id) => 'products/$id';

  /// How long an access token lasts. Sent with login and refresh, so both give
  /// the same lifetime.
  static const int tokenExpiresInMins = 30;
}
