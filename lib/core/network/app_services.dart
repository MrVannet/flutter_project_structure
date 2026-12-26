import 'package:dio/dio.dart';

import '../storage/secure_storage_service.dart';
import '../storage/session_model.dart';
import '../configs/config_reader.dart';
import '../fcm_services/crash_reporting/crash_reporting_service.dart';
import '../fcm_services/crash_reporting/current_screen.dart';
import '../fcm_services/performance/performance_service.dart';
import '../utils/constants.dart';
import '../utils/helpers/app_logger.dart';
import 'check_internet_service.dart';
import 'helper_service.dart';
import 'network_error_model.dart';
import 'result.dart';
import 'token/token_refresh_model.dart';
import 'token/token_refresh_service.dart';

/// The single place that sends HTTP requests.
class AppService {
  /// One configured Dio instance for the whole app; add interceptors here.
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 15),
    ),
  );

  /// Set the backend-specific adapter once during startup. Null preserves
  /// the original sign-out-on-401 behavior for apps without refresh support.
  static final TokenRefreshService _refresh = TokenRefreshService();
  static set tokenRefreshAdapter(TokenRefreshAdapter? adapter) {
    _refresh.adapter = adapter;
  }

  static void Function()? onSessionExpired;

  static void _notifyExpired() => onSessionExpired?.call();

  final HttpMethods httpMethods;
  final String endPoint;

  /// JSON body for POST / PUT / DELETE. `Content-Type: application/json` is
  /// sent only when there is one.
  final Object? data;
  final Map<String, dynamic>? queryParameters;

  /// Multipart body; takes precedence over [data].
  final FormData? formData;

  /// Sends the stored token. Pass false for requests made while signing in
  /// (login, register, forgot password): a stale token must not be sent,
  /// and their 401 (wrong password) must not end a session.
  final bool authenticated;

  /// The screen that started the request; the user may leave it meanwhile.
  final String? _screen = CurrentScreen.name;

  AppService({
    required this.httpMethods,
    required this.endPoint,
    this.data,
    this.queryParameters,
    this.formData,
    this.authenticated = true,
  });

  Future<Result<HttpResponse>> send() async {
    final url = ConfigReader.rootApi() + endPoint;
    final method = httpMethods.name.toUpperCase();
    AppLogger.log('[$method] request');

    try {
      final sent = authenticated ? await SecureStorageService.snapshot() : null;
      if (sent != null && !SecureStorageService.isCurrent(sent)) {
        return Failure(_unknownError());
      }
      try {
        final response = await _request(url, sent);
        if (sent != null && !SecureStorageService.isSameSession(sent)) {
          return Failure(_unknownError());
        }
        return _result(response);
      } on DioException catch (e) {
        if (e.response?.statusCode != 401 || sent == null) rethrow;
        final recovered = await _refresh.recover(
          sent,
          onExpired: _notifyExpired,
        );

        // Only bodyless GETs can be replayed by default. A write may already
        // have executed on the server, and multipart bodies are one-shot.
        if (recovered == null ||
            !SecureStorageService.isCurrent(recovered) ||
            httpMethods != HttpMethods.get ||
            data != null ||
            formData != null) {
          return Failure(_errorFromResponse(e.response!));
        }
        // Exactly one replay, with the same URL/method/query and new header.
        // A second resource 401 is returned as a failure, not another refresh.
        final response = await _request(url, recovered);
        if (!SecureStorageService.isSameSession(recovered)) {
          return Failure(_unknownError());
        }
        return _result(response);
      }
    } on DioException catch (e) {
      AppLogger.log('[$method] -> ${e.type} ${e.response?.statusCode}');
      final response = e.response;
      if (response != null) {
        final code = response.statusCode ?? 0;
        if (code >= 500) _report('$code');
        return Failure(_errorFromResponse(response));
      }
      if (_isConnectionFailure(e.type)) {
        final error = await _connectionError(e.type);
        if (e.error is FormatException) {
          _report('unreadable response');
        } else if (error.statusCode == Constants.codeTimeout) {
          _report('timeout');
        } else if (error.statusCode == Constants.codeServerUnavailable) {
          _report('server unavailable');
        }
        return Failure(error);
      }
      return Failure(_unknownError());
    } catch (_) {
      // Exceptions may contain headers, token values or response bodies.
      AppLogger.log('[$method] -> unexpected error');
      return Failure(_unknownError());
    }
  }

  /// For a repository that cannot use a 2xx [response]: reports it and gives
  /// the failure to return.
  Failure<T> unusable<T>(HttpResponse response) {
    _report('unexpected response');
    return Failure(
      NetworkErrorModel(
        title: Constants.unknownError,
        description: Constants.somethingWentWrong,
        statusCode: response.response.statusCode ?? Constants.codeUnknown,
      ),
    );
  }

  void _report(String error) => CrashReportingService.reportApiError(
    method: httpMethods.name,
    endPoint: endPoint,
    error: error,
    screen: _screen,
  );

  Future<Response<dynamic>> _request(String url, SessionSnapshot? session) {
    final headers = <String, dynamic>{'Accept': 'application/json'};
    if (session != null) {
      headers['Authorization'] = 'Bearer ${session.tokens.accessToken}';
    }
    if (formData == null && data != null) {
      headers['Content-Type'] = 'application/json';
    }
    return PerformanceService.measure(
      method: httpMethods.name,
      endPoint: endPoint,
      request: () => _dio.request<dynamic>(
        url,
        data: httpMethods == HttpMethods.get ? null : formData ?? data,
        queryParameters: queryParameters,
        options: Options(
          method: httpMethods.name.toUpperCase(),
          headers: headers,
          // Do not forward credentials across a redirect.
          followRedirects: session == null,
        ),
      ),
    );
  }

  Result<HttpResponse> _result(Response<dynamic> response) {
    final code = response.statusCode ?? 0;
    if (code >= 200 && code < 300) {
      return Success(HttpResponse(response));
    }
    return Failure(_errorFromResponse(response));
  }

  static bool _isConnectionFailure(DioExceptionType type) => switch (type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.connectionError ||
    DioExceptionType.unknown => true,
    // Wildcard: dio adds enum values over time (e.g. transformTimeout).
    _ => false,
  };

  NetworkErrorModel _unknownError() => NetworkErrorModel(
    title: Constants.unknownError,
    description: Constants.somethingWentWrong,
    statusCode: Constants.codeUnknown,
  );

  NetworkErrorModel _errorFromResponse(Response response) {
    final code = response.statusCode ?? Constants.codeUnknown;
    final body = response.data;
    if (body is Map<String, dynamic>) {
      return NetworkErrorModel.fromJson(body, statusCode: code);
    }
    return NetworkErrorModel(
      title: Constants.unknownError,
      description: Constants.somethingWentWrong,
      statusCode: code,
    );
  }

  /// Why a request could not complete: offline, server down, or (server
  /// reachable) too slow.
  Future<NetworkErrorModel> _connectionError(DioExceptionType type) async {
    switch (await CheckInternetService.check()) {
      case ConnectionStatus.offline:
        return NetworkErrorModel(
          title: Constants.noInternet,
          description: Constants.pleaseCheckInternet,
          statusCode: Constants.codeNetwork,
        );
      case ConnectionStatus.hostDown:
        return NetworkErrorModel(
          title: Constants.serverUnavailableTitle,
          description: Constants.serverUnavailable,
          statusCode: Constants.codeServerUnavailable,
        );
      case ConnectionStatus.hostReachable:
        if (_isTimeout(type)) {
          return NetworkErrorModel(
            title: Constants.timeoutTitle,
            description: Constants.timeout,
            statusCode: Constants.codeTimeout,
          );
        }
        return _unknownError();
    }
  }

  static bool _isTimeout(DioExceptionType type) =>
      type == DioExceptionType.connectionTimeout ||
      type == DioExceptionType.sendTimeout ||
      type == DioExceptionType.receiveTimeout;
}
