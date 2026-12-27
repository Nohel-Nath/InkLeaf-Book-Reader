import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/app.dart';
import 'package:inkleaf/app/core/exceptions/auth_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';
import 'package:inkleaf/app/presentation/modules/login/view_model/login_view_model.dart';
import 'package:inkleaf/app/presentation/base/otp_view_model.dart';
import 'package:inkleaf/app/presentation/modules/signup/view_model/signup_view_model.dart';
import 'package:inkleaf/app/presentation/modules/signup/view_model/verify_email_view_model.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'package:inkleaf/app/routes/post_auth_route.dart';
import 'package:inkleaf/app/utils/validators.dart';

import 'helpers/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository fake;

  setUp(() async {
    fake = FakeAuthRepository();
    await setUpDiWithFakeAuth(fake);
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
      expect(Validators.email('reader@example.com'), isNull);
      expect(Validators.email('  reader+tag@mail.example.co  '), isNull);
    });

    test('new password needs 8 characters, uppercase, number and symbol', () {
      expect(Validators.newPassword(''), isNotNull);
      expect(Validators.newPassword('Ab1!xyz'), isNotNull); // too short
      expect(Validators.newPassword('nohelcse16'), isNotNull); // no uppercase
      expect(Validators.newPassword('Nohelcse!!'), isNotNull); // no number
      expect(Validators.newPassword('Nohelcse16'), isNotNull); // no symbol
      expect(Validators.newPassword('NOHELCSE16!'), isNull);
      expect(Validators.newPassword('Nohelcse16!'), isNull);
      expect(Validators.newPassword('Passw0rd#'), isNull);
    });

    test('every listed special character is accepted, others are not', () {
      for (final c in Validators.specialCharacters.split('')) {
        expect(Validators.newPassword('Passw0rd$c'), isNull, reason: c);
      }
      // A character that is not in the list does not count as special.
      expect(Validators.newPassword('Passw0rd~'), isNotNull);
      expect(Validators.newPassword('Passw0rd '), isNotNull);
    });

    test('the hint and the error message show the allowed characters', () {
      final shown = '(${Validators.specialCharactersDisplay})';
      expect(Validators.passwordHint, contains(shown));
      expect(Validators.newPassword('Nohelcse16'), contains(shown));
      // Every allowed character really is in what the user sees.
      for (final c in Validators.specialCharacters.split('')) {
        expect(Validators.passwordHint, contains(c));
      }
    });

    test('confirm password must match', () {
      expect(Validators.confirmPassword('Password1!', ''), isNotNull);
      expect(Validators.confirmPassword('Password1!', 'Password2!'), isNotNull);
      expect(Validators.confirmPassword('Password1!', 'Password1!'), isNull);
    });
  });

  group('LoginViewModel', () {
    test('validates before logging in', () {
      final vm = LoginViewModel();
      expect(vm.validate(email: '', password: ''), isFalse);
      expect(vm.emailError.value, isNotNull);
      expect(vm.passwordError.value, isNotNull);
      expect(vm.validate(email: 'a@b.co', password: 'x'), isTrue);
      vm.dispose();
    });

    test('success', () async {
      final vm = LoginViewModel();
      final outcome = await vm.login(email: 'a@b.co', password: 'password1');
      expect(outcome, LoginOutcome.success);
      vm.dispose();
    });

    test('wrong password is shown under the password field', () async {
      fake.loginResult = const Result.error(
        AuthFailure(AuthFailureType.invalidCredentials),
      );
      final vm = LoginViewModel();
      final outcome = await vm.login(email: 'a@b.co', password: 'password1');
      expect(outcome, LoginOutcome.failed);
      expect(vm.passwordError.value, 'Wrong email or password.');
      vm.dispose();
    });

    test('unverified account gets a new code and goes to verification', () async {
      fake.loginResult = const Result.error(
        AuthFailure(AuthFailureType.emailNotConfirmed),
      );
      final vm = LoginViewModel();
      final outcome = await vm.login(email: 'a@b.co', password: 'password1');
      expect(outcome, LoginOutcome.needsVerification);
      expect(fake.resendCalls, 1);
      vm.dispose();
    });

    test('network failure is reported as a general message', () async {
      fake.loginResult = const Result.error(AuthFailure(AuthFailureType.network));
      final vm = LoginViewModel();
      final outcome = await vm.login(email: 'a@b.co', password: 'password1');
      expect(outcome, LoginOutcome.failed);
      expect(vm.errorMessage, contains('internet'));
      vm.dispose();
    });
  });

  group('SignupViewModel', () {
    test('passwords must match', () {
      final vm = SignupViewModel();
      final ok = vm.validate(
        email: 'a@b.co',
        password: 'Password1!',
        confirmPassword: 'Password2!',
      );
      expect(ok, isFalse);
      expect(vm.confirmPasswordError.value, 'Passwords do not match');
      vm.dispose();
    });

    test('an existing email is reported on the email field', () async {
      fake.registerResult = const Result.error(
        AuthFailure(AuthFailureType.emailAlreadyRegistered),
      );
      final vm = SignupViewModel();
      final created = await vm.register(email: 'a@b.co', password: 'password1');
      expect(created, isFalse);
      expect(
        vm.emailError.value,
        'An account with this email already exists.',
      );
      vm.dispose();
    });
  });

  group('post-login routing', () {
    test('admin goes to Admin home', () async {
      fake.roleResult = const Result.ok(UserRole.admin);
      expect(await resolvePostAuthRouteName(), AppRoutes.adminHome.name);
    });

    test('regular user goes to Home', () async {
      expect(await resolvePostAuthRouteName(), AppRoutes.home.name);
    });

    test('an unreadable role falls back to Home', () async {
      fake.roleResult = const Result.error(AuthFailure(AuthFailureType.network));
      expect(await resolvePostAuthRouteName(), AppRoutes.home.name);
    });
  });

  group('app start', () {
    testWidgets('no session opens Login', (tester) async {
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('a signed-in admin opens Admin home', (tester) async {
      fake
        ..session = true
        ..roleResult = const Result.ok(UserRole.admin);
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text("You're signed in as admin"), findsOneWidget);
      expect(find.text('reader@example.com'), findsOneWidget);
    });

    testWidgets('a signed-in reader opens Home', (tester) async {
      fake.session = true;
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsNothing);
      expect(find.text("You're signed in as admin"), findsNothing);
      expect(find.byType(Scaffold), findsWidgets);
    });
  });

  group('bottom navigation', () {
    Future<void> openMainScreen(WidgetTester tester) async {
      fake.session = true;
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }

    // Only the selected tab shows its label.
    Finder labelIn(String tab, String label) => find.descendant(
          of: find.byKey(Key('nav_$tab')),
          matching: find.text(label),
        );

    testWidgets('shows the four tabs with Home selected', (tester) async {
      await openMainScreen(tester);

      for (final tab in ['home', 'library', 'explore', 'profile']) {
        expect(find.byKey(Key('nav_$tab')), findsOneWidget);
      }
      expect(labelIn('home', 'Home'), findsOneWidget);
      expect(labelIn('library', 'Library'), findsNothing);
      expect(labelIn('explore', 'Explore'), findsNothing);
      expect(labelIn('profile', 'Profile'), findsNothing);
    });

    testWidgets('tapping a tab switches to it and moves the label', (tester) async {
      await openMainScreen(tester);

      await tester.tap(find.byKey(const Key('nav_library')));
      await tester.pumpAndSettle();
      expect(labelIn('library', 'Library'), findsOneWidget);
      expect(labelIn('home', 'Home'), findsNothing);
      expect(find.text('My Library'), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_explore')));
      await tester.pumpAndSettle();
      expect(labelIn('explore', 'Explore'), findsOneWidget);
      expect(labelIn('library', 'Library'), findsNothing);

      await tester.tap(find.byKey(const Key('nav_profile')));
      await tester.pumpAndSettle();
      expect(labelIn('profile', 'Profile'), findsOneWidget);
    });

    testWidgets('back on another tab returns to Home', (tester) async {
      await openMainScreen(tester);
      await tester.tap(find.byKey(const Key('nav_profile')));
      await tester.pumpAndSettle();
      expect(labelIn('profile', 'Profile'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(labelIn('home', 'Home'), findsOneWidget);
      expect(labelIn('profile', 'Profile'), findsNothing);
    });
  });

  group('profile screen', () {
    Future<void> openProfile(WidgetTester tester) async {
      fake.session = true;
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_profile')));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the account card and every row from the design', (tester) async {
      await openProfile(tester);

      // No name yet, so the card shows the email, with its first letter.
      expect(find.text('reader@example.com'), findsOneWidget);
      expect(find.text('R'), findsOneWidget);

      // The email is read-only, and there is no password row here.
      expect(find.text('Change password'), findsNothing);
      expect(find.byType(TextField), findsNothing);

      for (final text in [
        'Account',
        'Edit name',
        'Change image',
        'Reading',
        'Page turning',
        'Swipe',
        'Scroll',
        'Log out',
        'Delete account',
      ]) {
        await tester.ensureVisible(find.text(text));
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('the Swipe / Scroll switch changes the selection', (tester) async {
      await openProfile(tester);
      await tester.ensureVisible(find.byKey(const Key('reading_mode_scroll')));

      TextStyle? styleOf(String label) =>
          tester.widget<Text>(find.text(label)).style;
      expect(styleOf('Swipe')!.fontWeight, FontWeight.w600);
      expect(styleOf('Scroll')!.fontWeight, FontWeight.w400);

      await tester.tap(find.byKey(const Key('reading_mode_scroll')));
      await tester.pumpAndSettle();
      expect(styleOf('Scroll')!.fontWeight, FontWeight.w600);
      expect(styleOf('Swipe')!.fontWeight, FontWeight.w400);
    });
  });

  group('code screen', () {
    Future<void> openCodeScreen(WidgetTester tester) async {
      fake.loginResult = const Result.error(
        AuthFailure(AuthFailureType.emailNotConfirmed),
      );
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'reader@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'Password1!');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Check your email'), findsOneWidget);
    }

    Future<void> typeCode(WidgetTester tester, String code) async {
      for (var i = 0; i < code.length; i++) {
        await tester.enterText(find.byType(TextField).at(i), code[i]);
        await tester.pump();
      }
    }

    testWidgets('has no Verify button and verifies by itself on the 6th digit', (tester) async {
      await openCodeScreen(tester);
      expect(find.text('Verify email'), findsNothing);
      expect(find.byType(ElevatedButton), findsNothing);

      await typeCode(tester, '123456');
      // Step the clock by hand: the success screen animates for as long as it
      // is visible, so pumpAndSettle would run past its 5-second countdown.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Email verified'), findsOneWidget);

      // Let the success screen's countdown finish so no timer is left over.
      await tester.pump(const Duration(seconds: 7));
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('a spinner shows while the code is being checked', (tester) async {
      await openCodeScreen(tester);
      final completer = Completer<Result<void>>();
      fake.verifyFuture = completer.future;

      await typeCode(tester, '123456');
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(const Result.ok(null));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Email verified'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('a wrong code shows the error and empties the boxes', (tester) async {
      await openCodeScreen(tester);
      fake.verifyResult = const Result.error(
        AuthFailure(AuthFailureType.invalidOrExpiredCode),
      );

      await typeCode(tester, '123456');
      await tester.pumpAndSettle();

      expect(find.text('The code is wrong or has expired.'), findsOneWidget);
      for (var i = 0; i < 6; i++) {
        expect(
          tester.widget<TextField>(find.byType(TextField).at(i)).controller!.text,
          isEmpty,
        );
      }
      expect(find.text('Email verified'), findsNothing);
    });

    test('asking for a new code twice quickly sends only one', () async {
      final vm = VerifyEmailViewModel();
      vm.secondsLeft.value = 0;
      final first = vm.resend(email: 'a@b.co');
      final second = vm.resend(email: 'a@b.co');
      await Future.wait([first, second]);
      expect(fake.resendCalls, 1);
      expect(vm.secondsLeft.value, OtpViewModel.resendDelaySeconds);
      vm.dispose();
    });
  });

  group('login screen', () {
    testWidgets('shows field errors and does not call the server', (tester) async {
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log in'));
      await tester.pump();
      expect(find.text('Email cannot be empty'), findsOneWidget);
      expect(find.text('Password cannot be empty'), findsOneWidget);
      expect(fake.lastEmail, isNull);
    });

    testWidgets('typed text and focus are gone after opening Create an account', (tester) async {
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'reader@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'Password1!');
      await tester.pump();

      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      expect(find.text('Create your account'), findsOneWidget);

      // Back on the login screen the fields are empty and nothing has focus.
      await tester.ensureVisible(find.text('Log in'));
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        isEmpty,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        isEmpty,
      );
      expect(FocusManager.instance.primaryFocus?.context?.widget is EditableText, isFalse);
    });

    testWidgets('a successful login clears the form', (tester) async {
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'reader@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'Password1!');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      // Logged in: the login screen is gone and no field is focused.
      expect(find.text('Welcome back'), findsNothing);
      expect(FocusManager.instance.primaryFocus?.context?.widget is EditableText, isFalse);
    });

    testWidgets('an unverified account is taken to the code screen', (tester) async {
      fake.loginResult = const Result.error(
        AuthFailure(AuthFailureType.emailNotConfirmed),
      );
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'reader@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'password1');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(find.text('Check your email'), findsOneWidget);
      expect(
        find.textContaining('reader@example.com', findRichText: true),
        findsOneWidget,
      );
    });
  });
}
