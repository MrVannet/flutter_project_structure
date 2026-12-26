// Analytics is off here: no Firebase calls.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_project_structure/core/fcm_services/analytics/analytics_service.dart';
import 'package:flutter_project_structure/core/configs/config_reader.dart';
import 'package:flutter_project_structure/core/configs/environment.dart';
import 'package:flutter_project_structure/core/fcm_services/crash_reporting/current_screen.dart';
import 'package:flutter_project_structure/core/routes/config_router.dart';
import 'package:flutter_project_structure/core/storage/secure_storage_service.dart';
import 'package:flutter_project_structure/core/storage/shared_preference_service.dart';

/// Records the names that the analytics observer would send.
class _Screens extends NavigatorObserver {
  final List<String?> names = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      names.add(route.settings.name);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('does nothing when the setting is off', () async {
    expect(ConfigReader.analyticsEnabled, isFalse);
    await AnalyticsService.initialize();
    expect(AnalyticsService.navigatorObservers, isEmpty);
    AnalyticsService.logLogin();
    AnalyticsService.logProductOpened(1);
  });

  test('analytics and performance are on for SIT only', () {
    for (final env in Environment.values) {
      final config = jsonDecode(File(env.configFile).readAsStringSync()) as Map;
      expect(config['analytics_enabled'], env == Environment.sit);
      expect(config['performance_enabled'], env == Environment.sit);
    }
  });

  testWidgets('screens have fixed names, without IDs', (tester) async {
    SharedPreferences.setMockInitialValues({'first_launch_done': true});
    FlutterSecureStorage.setMockInitialValues({});
    await SharedPreferenceService.init();
    await SecureStorageService.init();
    await SecureStorageService.saveTokens(accessToken: 'test');
    final screens = _Screens();
    final ready = ValueNotifier(true);
    addTearDown(ready.dispose);
    final router = ConfigRouter.createRouter(
      startupReady: ready,
      observers: [screens],
    );
    addTearDown(router.dispose);
    for (final route in router.configuration.routes.cast<GoRoute>()) {
      expect(route.name, matches(RegExp(r'^[a-z_]+$')), reason: route.path);
    }

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    router.push(AppRoutes.product(42));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(screens.names, ['home', 'product_detail']);

    expect(CurrentScreen.name, 'product_detail');
    router.pop();
    await tester.pumpAndSettle();
    expect(CurrentScreen.name, 'home');
    router.go(AppRoutes.products);
    // Before the screen is built: its first request must have its name.
    await tester.pump();
    expect(CurrentScreen.name, 'products');
    await tester.pump(const Duration(seconds: 1));
    expect(CurrentScreen.name, 'products');
  });
}
