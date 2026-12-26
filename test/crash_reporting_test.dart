import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_project_structure/core/configs/config_reader.dart';
import 'package:flutter_project_structure/core/fcm_services/crash_reporting/crash_reporting_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('does nothing when the setting is off', () async {
    expect(ConfigReader.crashlyticsEnabled, isFalse);
    final before = FlutterError.onError;
    await CrashReportingService.initialize();
    expect(FlutterError.onError, same(before));
  });

  test('removes request and response content from error text', () {
    final request = RequestOptions(path: 'https://host/users?token=secret');
    final dio = CrashReportingService.describe(
      DioException(
        requestOptions: request,
        type: DioExceptionType.badResponse,
        message: 'secret',
        response: Response(requestOptions: request, statusCode: 500),
      ),
    );
    expect(dio, 'DioException: badResponse, status 500');
    expect(
      CrashReportingService.describe(
        const FormatException('bad', '{"token":"secret"}'),
      ),
      isNot(contains('secret')),
    );
    expect(
      CrashReportingService.describe(StateError('No element')),
      contains('No element'),
    );
  });

  test('API errors have endpoint and screen, one issue per endpoint', () {
    final sent = <(String, String)>[];
    addTearDown(() => CrashReportingService.apiReporter = null);
    void report(String endPoint) => CrashReportingService.reportApiError(
      method: 'get',
      endPoint: endPoint,
      error: '500',
      screen: 'products',
    );
    report('products'); // off: nothing happens
    CrashReportingService.apiReporter = (error, stack) async {
      sent.add((error, '$stack'));
      throw Exception('offline');
    };
    report('products?q=secret');
    report('products/7');
    report('users/8f14e45f-ceea-467f-a8e2-0c1d2e3f4a5b/orders');
    expect(sent.map((e) => e.$1), [
      'API error: GET products -> 500, screen products',
      'API error: GET products/{id} -> 500, screen products',
      'API error: GET users/{id}/orders -> 500, screen products',
    ]);
    expect(sent.map((e) => e.$2).toSet(), hasLength(3));
    expect(sent.join(), isNot(contains('secret')));
  });

  test('reports framework and async errors, and survives a failed report', () {
    final oldFlutter = FlutterError.onError;
    final oldPlatform = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = oldFlutter;
      PlatformDispatcher.instance.onError = oldPlatform;
    });
    final sent = <String>[];
    var shown = 0;
    FlutterError.onError = (_) => shown++;
    CrashReportingService.installHandlers((error, stack) async {
      sent.add(error);
      throw Exception('offline');
    });

    FlutterError.onError!(FlutterErrorDetails(exception: StateError('one')));
    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('quiet'), silent: true),
    );
    final handled = PlatformDispatcher.instance.onError!(
      StateError('two'),
      StackTrace.current,
    );

    expect(sent, ['Bad state: one', 'Bad state: two']);
    expect(shown, 2);
    expect(handled, isFalse);
  });
}
