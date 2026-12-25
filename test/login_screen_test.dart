import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_project_structure/core/network/network_error_model.dart';
import 'package:flutter_project_structure/core/network/result.dart';
import 'package:flutter_project_structure/core/storage/shared_preference_service.dart';
import 'package:flutter_project_structure/core/utils/app_language.dart';
import 'package:flutter_project_structure/features/auth/model/auth_model.dart';
import 'package:flutter_project_structure/features/auth/repository/auth_repository.dart';
import 'package:flutter_project_structure/features/auth/view/login_screen.dart';
import 'package:flutter_project_structure/features/auth/viewmodel/auth_view_model_bloc.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this._onLogin);

  final Future<Result<AuthModel>> Function(LoginRequest request) _onLogin;

  @override
  Future<Result<AuthModel>> login(LoginRequest request) => _onLogin(request);

  @override
  Future<void> logout() async {}
}

Widget _buildTestApp(AuthViewModelBloc bloc) {
  return BlocProvider<AuthViewModelBloc>.value(
    value: bloc,
    child: ValueListenableBuilder<Locale>(
      valueListenable: AppLanguage.locale,
      builder: (context, locale, _) => MaterialApp(
        locale: locale,
        supportedLocales: AppLanguage.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const LoginScreen(),
      ),
    ),
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'first_launch_done': true});
    await SharedPreferenceService.init();
    await initializeDateFormatting();
    await AppLanguage.setLanguage('en');
  });

  testWidgets('renders cleanly across compact, mobile, and wide layouts', (
    tester,
  ) async {
    final bloc = AuthViewModelBloc(
      _FakeAuthRepository(
        (_) async => const Success(AuthModel(accessToken: 't')),
      ),
    );
    addTearDown(bloc.close);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    for (final size in [
      const Size(320, 640),
      const Size(390, 844),
      const Size(800, 600),
      const Size(1100, 800),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'overflow at $size');
    }

    expect(find.text('Login'), findsNWidgets(2));
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('every button is large enough to tap', (tester) async {
    final semantics = tester.ensureSemantics();
    final bloc = AuthViewModelBloc(
      _FakeAuthRepository(
        (_) async => const Success(AuthModel(accessToken: 't')),
      ),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('toggles password visibility', (tester) async {
    final bloc = AuthViewModelBloc(
      _FakeAuthRepository(
        (_) async => const Success(AuthModel(accessToken: 't')),
      ),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    TextField passwordField() =>
        tester.widget<TextField>(find.byType(TextField).last);

    expect(passwordField().obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(passwordField().obscureText, isFalse);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(passwordField().obscureText, isTrue);
  });

  testWidgets('validates empty fields before submitting', (tester) async {
    var calls = 0;
    final bloc = AuthViewModelBloc(
      _FakeAuthRepository((_) async {
        calls++;
        return const Success(AuthModel(accessToken: 't'));
      }),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Login').last);
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(find.text('This field is required'), findsNWidgets(2));
  });

  testWidgets('shows loading state and inline error banner on failure', (
    tester,
  ) async {
    final completer = Completer<Result<AuthModel>>();
    final bloc = AuthViewModelBloc(
      _FakeAuthRepository((_) => completer.future),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'emilys');
    await tester.enterText(find.byType(TextFormField).last, 'wrongpass');
    await tester.tap(find.text('Login').last);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField).first).enabled,
      isFalse,
    );

    completer.complete(
      Failure(
        NetworkErrorModel(
          title: 'Error',
          description: 'Invalid credentials',
          statusCode: 401,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Only in the form, not in a SnackBar as well.
    expect(find.text('Invalid credentials'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
  });

  testWidgets('switches language between English and Khmer', (tester) async {
    final bloc = AuthViewModelBloc(
      _FakeAuthRepository(
        (_) async => const Success(AuthModel(accessToken: 't')),
      ),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsNWidgets(2));

    await tester.tap(find.text('ខ្មែរ'));
    await tester.pumpAndSettle();
    expect(find.text('ចូលគណនី'), findsNWidgets(2));
    expect(find.text('ឈ្មោះអ្នកប្រើ'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsNWidgets(2));
  });
}
