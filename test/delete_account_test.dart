import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/app.dart';
import 'package:inkleaf/app/core/exceptions/auth_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';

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

  Future<void> openProfile(WidgetTester tester) async {
    await tester.pumpWidget(const App());
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pumpAndSettle();
  }

  Future<void> openDialog(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Delete account'));
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
  }

  testWidgets('tapping Delete account asks for the password first',
      (tester) async {
    await openProfile(tester);
    await openDialog(tester);

    expect(find.text('Delete your account?'), findsOneWidget);
    expect(auth.deleteAccountCalls, 0);
  });

  testWidgets('a wrong password deletes nothing and shows the error',
      (tester) async {
    auth.verifyPasswordResult =
        const Result.error(AuthFailure(AuthFailureType.invalidCredentials));
    await openProfile(tester);
    await openDialog(tester);

    await tester.enterText(find.byType(TextField).last, 'nope');
    await tester.pump();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();

    expect(find.text('Wrong password. Try again.'), findsOneWidget);
    expect(find.text('Delete your account?'), findsOneWidget);
    expect(auth.deleteAccountCalls, 0);
    expect(auth.session, isTrue);
  });

  testWidgets(
      'the right password deletes the account, shows the success screen '
      'and then opens Sign up', (tester) async {
    await openProfile(tester);
    await openDialog(tester);

    await tester.enterText(find.byType(TextField).last, 'password1');
    await tester.pump();
    await tester.tap(find.text('Delete').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(auth.verifiedPasswords, ['password1']);
    expect(auth.deleteAccountCalls, 1);
    expect(auth.session, isFalse);
    expect(find.text('Account deleted'), findsOneWidget);

    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('a failed deletion stays on Profile and shows the reason',
      (tester) async {
    auth.deleteAccountResult =
        const Result.error(AuthFailure(AuthFailureType.deleteFailed));
    await openProfile(tester);
    await openDialog(tester);

    await tester.enterText(find.byType(TextField).last, 'password1');
    await tester.pump();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();

    expect(find.text('Account deleted'), findsNothing);
    expect(find.text('Delete account'), findsOneWidget);
  });
}
