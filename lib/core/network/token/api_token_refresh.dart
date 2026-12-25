import 'package:dio/dio.dart';

import '../../configs/config_reader.dart';
import '../../storage/session_model.dart';
import '../api_endpoints.dart';
import 'token_refresh_model.dart';

/// Gets a new token pair from the API when the access token has expired. Set
/// as `AppService.tokenRefreshAdapter` in `main.dart`.
///
/// Has its own client: going through AppService could start another refresh.
abstract final class ApiTokenRefresh {
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      // Do not forward the refresh token across a redirect.
      followRedirects: false,
    ),
  );

  static Future<TokenRefreshResult> refresh(String refreshToken) async {
    try {
      final response = await _dio.post<dynamic>(
        ConfigReader.rootApi() + ApiEndPoint.refreshToken,
        data: {
          'refreshToken': refreshToken,
          'expiresInMins': ApiEndPoint.tokenExpiresInMins,
        },
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) return const TokenRefreshUnavailable();
      final access = body['accessToken'];
      final next = body['refreshToken'];
      // The API replaces both tokens, so a missing one is not a usable answer.
      if (access is! String || next is! String) {
        return const TokenRefreshUnavailable();
      }
      return TokenRefreshed(TokenPair(accessToken: access, refreshToken: next));
    } on DioException catch (e) {
      // 403: invalid or expired refresh token. 401: no refresh token.
      final code = e.response?.statusCode;
      return code == 401 || code == 403
          ? const TokenRefreshRejected()
          : const TokenRefreshUnavailable();
    }
  }
}
