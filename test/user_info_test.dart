// Local fake repository only: no backend calls.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_project_structure/core/network/network_error_model.dart';
import 'package:flutter_project_structure/core/network/result.dart';
import 'package:flutter_project_structure/core/storage/secure_storage_service.dart';
import 'package:flutter_project_structure/core/storage/shared_preference_service.dart';
import 'package:flutter_project_structure/core/utils/app_language.dart';
import 'package:flutter_project_structure/features/home_screen/view/home_screen.dart';
import 'package:flutter_project_structure/features/user_info/model/user_model.dart';
import 'package:flutter_project_structure/features/user_info/repository/user_info_repository.dart';
import 'package:flutter_project_structure/features/user_info/view/user_info_screen.dart';
import 'package:flutter_project_structure/features/user_info/viewmodel/user_info_view_model_cubit.dart';
import 'package:flutter_project_structure/main.dart';

// Same shape as the auth/me response, with made-up values.
const _json = <String, dynamic>{
  'username': 'sample',
  'firstName': 'Sample',
  'lastName': 'Person',
  'role': 'admin',
  'email': 'sample@example.com',
  'phone': '000 000',
  'age': 29,
  'gender': 'female',
  'birthDate': '1996-5-30',
  'bloodGroup': 'O-',
  'height': 193.24,
  'weight': 63,
  'address': {'address': '1 Main Street', 'city': 'Town', 'country': 'Land'},
  'university': 'Sample University',
  'company': {'name': 'Acme', 'title': 'Engineer', 'department': 'Research'},
};

final _error = NetworkErrorModel(
  title: 'Error',
  description: 'server is down',
  statusCode: 500,
);

/// Answers with [results] in order, then keeps repeating the last one.
class _FakeRepository implements UserInfoRepository {
  _FakeRepository(this.results);

  final List<Result<UserModel>> results;
  int calls = 0;
  Completer<void>? gate;

  @override
  Future<Result<UserModel>> getUserInfo() async {
    final index = calls++;
    await gate?.future;
    return results[index < results.length ? index : results.length - 1];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'first_launch_done': true});
    FlutterSecureStorage.setMockInitialValues({});
    await SharedPreferenceService.init();
    await SecureStorageService.init();
    await initializeDateFormatting();
    AppLanguage.init();
  });

  group('UserModel', () {
    test('reads the API fields', () {
      final user = UserModel.fromJson(_json);
      expect(user.isValid, isTrue);
      expect(user.fullName, 'Sample Person');
      expect(user.birthDate, DateTime(1996, 5, 30));
      expect(user.address, '1 Main Street, Town, Land');
      expect(user.height, 193.24);
      expect(user.companyName, 'Acme');
    });

    test('missing or wrong types become null instead of throwing', () {
      final user = UserModel.fromJson({
        'username': 'sample',
        'firstName': 5,
        'age': '29',
        'birthDate': 'soon',
        'height': 'tall',
        'address': 'text',
        'company': [],
        'email': ' ',
      });
      expect(user.fullName, 'sample');
      expect(user.age, isNull);
      expect(user.birthDate, isNull);
      expect(user.height, isNull);
      expect(user.address, isNull);
      expect(user.companyName, isNull);
      expect(user.email, isNull);
      expect(UserModel.fromJson({}).isValid, isFalse);
    });
  });

  group('UserInfoViewModelCubit', () {
    test('loads once for simultaneous calls', () async {
      final repository = _FakeRepository([Success(UserModel.fromJson(_json))]);
      final cubit = UserInfoViewModelCubit(repository);
      await Future.wait([cubit.load(), cubit.load()]);
      expect(repository.calls, 1);
      expect(cubit.state, isA<UserInfoViewModelLoaded>());
      await cubit.close();
    });

    test('a failed reload keeps the loaded user', () async {
      final cubit = UserInfoViewModelCubit(
        _FakeRepository([Success(UserModel.fromJson(_json)), Failure(_error)]),
      );
      await cubit.load();
      await cubit.load();
      final state = cubit.state as UserInfoViewModelLoaded;
      expect(state.user.username, 'sample');
      expect(state.reloadError, _error);
      await cubit.close();
    });

    test('can close while loading', () async {
      final repository = _FakeRepository([Failure(_error)])
        ..gate = Completer<void>();
      final cubit = UserInfoViewModelCubit(repository);
      final pending = cubit.load();
      await cubit.close();
      repository.gate!.complete();
      await pending;
    });
  });

  group('UserInfoScreen', () {
    Future<void> open(WidgetTester tester, UserInfoRepository repository) =>
        tester.pumpWidget(
          MaterialApp(
            home: BlocProvider(
              create: (_) => UserInfoViewModelCubit(repository)..load(),
              child: const UserInfoScreen(),
            ),
          ),
        );

    testWidgets('shows the user on compact and wide layouts', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await open(tester, _FakeRepository([Success(UserModel.fromJson(_json))]));
      for (final size in [const Size(320, 640), const Size(1100, 800)]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Sample Person'), findsOneWidget);
      }
      await tester.binding.setSurfaceSize(const Size(800, 2400));
      await tester.pumpAndSettle();
      for (final text in [
        '@sample',
        'sample@example.com',
        'Female',
        '193.24 cm',
        '63 kg',
        'Acme',
        'Sample University',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('failure shows the message and Retry recovers', (tester) async {
      await open(
        tester,
        _FakeRepository([Failure(_error), Success(UserModel.fromJson(_json))]),
      );
      await tester.pumpAndSettle();
      expect(find.text('server is down'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Sample Person'), findsOneWidget);
    });

    testWidgets('pull to refresh reloads and reports a failure', (
      tester,
    ) async {
      final repository = _FakeRepository([
        Success(UserModel.fromJson(_json)),
        Failure(_error),
      ]);
      await open(tester, repository);
      await tester.pumpAndSettle();
      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(repository.calls, 2);
      expect(find.text('server is down'), findsOneWidget);
      expect(find.text('Sample Person'), findsOneWidget);
    });
  });

  testWidgets('home opens user info and back returns', (tester) async {
    await SecureStorageService.saveTokens(accessToken: 'test');
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('User info'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(UserInfoScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(UserInfoScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
