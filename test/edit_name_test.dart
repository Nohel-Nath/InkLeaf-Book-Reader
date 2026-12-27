import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/app.dart';
import 'package:inkleaf/app/core/exceptions/profile_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/profile_entity.dart';
import 'package:inkleaf/app/domain/use_case/update_profile_name_use_case.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/edit_name_dialog.dart';
import 'package:inkleaf/app/utils/name_formatter.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_profile_repository.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profile;

  setUp(() async {
    auth = FakeAuthRepository()..session = true;
    profile = FakeProfileRepository();
    await setUpDiWithFakeAuth(auth, profile: profile);
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('name rules', () {
    test('first letter is capitalised, the rest is kept as typed', () {
      expect(NameFormatter.normalize('nohel'), 'Nohel');
      expect(NameFormatter.normalize('nohel kumar nath'), 'Nohel kumar nath');
      expect(NameFormatter.normalize('mcDonald'), 'McDonald');
      expect(NameFormatter.normalize('nOHEL'), 'NOHEL');
      expect(NameFormatter.normalize('élodie'), 'Élodie');
      expect(NameFormatter.normalize('  mary  '), 'Mary');
      // A script without capitals is left exactly as it is.
      expect(NameFormatter.normalize('নোহেল'), 'নোহেল');
    });

    test('the use case saves the cleaned-up name', () async {
      final useCase = getIt<UpdateProfileNameUseCase>();
      final result = await useCase(name: '  nohel kumar ');
      expect(result is Ok<ProfileEntity>, isTrue);
      expect(profile.savedNames, ['Nohel kumar']);
    });

    test('empty and too-long names are refused without saving', () async {
      final useCase = getIt<UpdateProfileNameUseCase>();

      final empty = await useCase(name: '   ');
      expect(empty is Error<ProfileEntity>, isTrue);
      expect(
        ((empty as Error<ProfileEntity>).error as ProfileFailure).type,
        ProfileFailureType.invalidName,
      );

      final tooLong = await useCase(name: 'a' * 81);
      expect(tooLong is Error<ProfileEntity>, isTrue);

      final longestAllowed = await useCase(name: 'a' * 80);
      expect(longestAllowed is Ok<ProfileEntity>, isTrue);

      expect(profile.savedNames, ['A${'a' * 79}']);
    });
  });

  group('Edit name on the Profile screen', () {
    Future<void> openProfile(WidgetTester tester) async {
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_profile')));
      await tester.pumpAndSettle();
    }

    Future<void> openDialog(WidgetTester tester) async {
      await openProfile(tester);
      await tester.ensureVisible(find.text('Edit name'));
      await tester.tap(find.text('Edit name'));
      await tester.pumpAndSettle();
      expect(find.byType(EditNameDialog), findsOneWidget);
    }

    Finder dialogField() => find.descendant(
          of: find.byType(EditNameDialog),
          matching: find.byType(TextField),
        );

    testWidgets('opens a dialog with the field, Cancel and Save', (tester) async {
      await openDialog(tester);

      expect(dialogField(), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('cannot be dismissed by tapping outside or by the back button', (tester) async {
      await openDialog(tester);

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(EditNameDialog), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(EditNameDialog), findsOneWidget);
    });

    testWidgets('Cancel closes it without saving', (tester) async {
      await openDialog(tester);
      await tester.enterText(dialogField(), 'someone');

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(EditNameDialog), findsNothing);
      expect(profile.savedNames, isEmpty);
    });

    testWidgets('the first letter is capitalised as the user types', (tester) async {
      await openDialog(tester);

      await tester.enterText(dialogField(), 'nohel kumar');
      await tester.pump();

      expect(
        tester.widget<TextField>(dialogField()).controller!.text,
        'Nohel kumar',
      );
    });

    testWidgets('an empty name shows an error and keeps the dialog open', (tester) async {
      await openDialog(tester);
      await tester.enterText(dialogField(), '   ');

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Name cannot be empty'), findsOneWidget);
      expect(find.byType(EditNameDialog), findsOneWidget);
      expect(profile.savedNames, isEmpty);
    });

    testWidgets('Save stores the name, closes, and the card updates at once', (tester) async {
      await openDialog(tester);
      await tester.enterText(dialogField(), 'nohel kumar');

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(EditNameDialog), findsNothing);
      expect(profile.savedNames, ['Nohel kumar']);

      // The card now shows the name, with the email underneath and two initials.
      expect(find.text('Nohel kumar'), findsOneWidget);
      expect(find.text('reader@example.com'), findsOneWidget);
      expect(find.text('NK'), findsOneWidget);
    });

    testWidgets('a saved name is loaded and pre-filled next time', (tester) async {
      profile.name = 'Old Name';
      await openProfile(tester);

      expect(find.text('Old Name'), findsOneWidget);
      expect(find.text('ON'), findsOneWidget);

      await tester.ensureVisible(find.text('Edit name'));
      await tester.tap(find.text('Edit name'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(dialogField()).controller!.text, 'Old Name');
    });

    testWidgets('shows a spinner while saving and blocks Cancel', (tester) async {
      final gate = Completer<void>();
      profile.updateGate = gate.future;
      await openDialog(tester);
      await tester.enterText(dialogField(), 'nohel');

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(EditNameDialog),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'), warnIfMissed: false);
      await tester.pump();
      expect(find.byType(EditNameDialog), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(EditNameDialog), findsNothing);
    });

    testWidgets('a failed save shows the error and keeps the dialog open', (tester) async {
      profile.updateFailure = const Result.error(
        ProfileFailure(ProfileFailureType.network),
      );
      await openDialog(tester);
      await tester.enterText(dialogField(), 'nohel');

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(EditNameDialog), findsOneWidget);
      expect(
        find.text('No internet connection. Please check it and try again.'),
        findsOneWidget,
      );
      // The name on the card is unchanged.
      expect(find.text('reader@example.com'), findsOneWidget);

      // Editing the text clears the error, and a retry can succeed.
      profile.updateFailure = null;
      await tester.enterText(dialogField(), 'nohel k');
      await tester.pump();
      expect(find.textContaining('No internet connection'), findsNothing);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(EditNameDialog), findsNothing);
      expect(find.text('Nohel k'), findsOneWidget);
    });
  });
}
