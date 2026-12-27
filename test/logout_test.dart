import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/app.dart';
import 'package:inkleaf/app/core/exceptions/auth_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';
import 'package:inkleaf/app/domain/use_case/log_out_use_case.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/circle_icon_button.dart';

import 'helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository auth;

  setUp(() async {
    auth = FakeAuthRepository()..session = true;
    await setUpDiWithFakeAuth(auth);
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('LogOutUseCase', () {
    test('succeeds when the session is removed', () async {
      final result = await getIt<LogOutUseCase>()();
      expect(result is Ok<void>, isTrue);
      expect(auth.session, isFalse);
    });

    test('still succeeds if the server could not be told, once the session is gone', () async {
      auth.logoutResult = const Result.error(AuthFailure(AuthFailureType.network));
      final result = await getIt<LogOutUseCase>()();
      expect(result is Ok<void>, isTrue);
      expect(auth.session, isFalse);
    });

    test('fails when the user is still logged in afterwards', () async {
      auth
        ..logoutClearsSession = false
        ..logoutResult = const Result.error(AuthFailure(AuthFailureType.network));
      final result = await getIt<LogOutUseCase>()();
      expect(result is Error<void>, isTrue);
      expect(auth.session, isTrue);
    });
  });

  group('Log out on the Profile screen', () {
    Future<void> openProfile(WidgetTester tester) async {
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_profile')));
      await tester.pumpAndSettle();
    }

    Future<void> tapLogOut(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Log out'));
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
    }

    testWidgets('logs out and returns to the Login screen', (tester) async {
      await openProfile(tester);
      await tapLogOut(tester);

      expect(auth.logoutCalls, 1);
      expect(auth.session, isFalse);
      expect(find.text('Welcome back'), findsOneWidget);
      // The signed-in screens are gone.
      expect(find.byKey(const Key('nav_profile')), findsNothing);
    });

    testWidgets('Back after logging out does not return to the profile', (tester) async {
      await openProfile(tester);
      await tapLogOut(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nav_profile')), findsNothing);
    });

    testWidgets('goes to Login even if the server could not be reached', (tester) async {
      auth.logoutResult = const Result.error(AuthFailure(AuthFailureType.network));
      await openProfile(tester);
      await tapLogOut(tester);

      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('stays on the profile with a message if logging out did not work', (tester) async {
      auth
        ..logoutClearsSession = false
        ..logoutResult = const Result.error(AuthFailure(AuthFailureType.network));
      await openProfile(tester);
      await tapLogOut(tester);

      expect(find.text('Welcome back'), findsNothing);
      expect(find.byKey(const Key('nav_profile')), findsOneWidget);
      expect(
        find.text('No internet connection. Please check it and try again.'),
        findsOneWidget,
      );

      // The user can try again.
      auth
        ..logoutClearsSession = true
        ..logoutResult = const Result.ok(null);
      await tester.pump(const Duration(seconds: 5)); // let the message go away
      await tapLogOut(tester);
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('after logging out the user must log in again to get back in', (tester) async {
      await openProfile(tester);
      await tapLogOut(tester);

      await tester.enterText(find.byType(TextField).at(0), 'reader@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'Password1!');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('nav_home')), findsOneWidget);
    });
  });

  group('Log out on the Admin screen', () {
    testWidgets('logs out and returns to the Login screen', (tester) async {
      auth.roleResult = const Result.ok(UserRole.admin);
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text("You're signed in as admin"), findsOneWidget);

      await tester.tap(find.byType(CircleIconButton));
      await tester.pumpAndSettle();

      expect(auth.logoutCalls, 1);
      expect(find.text('Welcome back'), findsOneWidget);
    });
  });
}
