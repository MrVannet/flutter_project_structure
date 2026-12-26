import 'package:dio/dio.dart';

import '../../configs/config_reader.dart';
import '../../fcm_services/crash_reporting/crash_reporting_service.dart';
import '../../fcm_services/crash_reporting/current_screen.dart';
import '../../fcm_services/performance/performance_service.dart';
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
      final response = await PerformanceService.measure(
        method: 'post',
        endPoint: ApiEndPoint.refreshToken,
        request: () => _dio.post<dynamic>(
          ConfigReader.rootApi() + ApiEndPoint.refreshToken,
          data: {
            'refreshToken': refreshToken,
            'expiresInMins': ApiEndPoint.tokenExpiresInMins,
          },
        ),
      );
      final body = response.data;
      final access = body is Map<String, dynamic> ? body['accessToken'] : null;
      final next = body is Map<String, dynamic> ? body['refreshToken'] : null;
      // The API replaces both tokens, so a missing one is not a usable answer.
      if (access is! String || next is! String) {
        _report('unexpected response');
        return const TokenRefreshUnavailable();
      }
      return TokenRefreshed(TokenPair(accessToken: access, refreshToken: next));
    } on DioException catch (e) {
      // 403: invalid or expired refresh token. 401: no refresh token.
      final code = e.response?.statusCode;
      if (code != null && code >= 500) _report('$code');
      return code == 401 || code == 403
          ? const TokenRefreshRejected()
          : const TokenRefreshUnavailable();
    }
  }

  static void _report(String error) => CrashReportingService.reportApiError(
    method: 'post',
    endPoint: ApiEndPoint.refreshToken,
    error: error,
    screen: CurrentScreen.name,
  );
}
