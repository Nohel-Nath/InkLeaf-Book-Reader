import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/app.dart';
import 'package:inkleaf/app/core/exceptions/profile_failure.dart';
import 'package:inkleaf/app/core/services/camera_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/profile_entity.dart';
import 'package:inkleaf/app/domain/use_case/update_profile_avatar_use_case.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/change_image_dialog.dart';
import 'package:inkleaf/app/presentation/modules/profile/widget/profile_card.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_image_services.dart';
import 'helpers/fake_profile_repository.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profile;
  late FakeCameraService camera;
  late FakeCropService crop;

  setUp(() async {
    auth = FakeAuthRepository()..session = true;
    profile = FakeProfileRepository();
    camera = FakeCameraService();
    crop = FakeCropService();
    await setUpDiWithFakeAuth(
      auth,
      profile: profile,
      camera: camera,
      crop: crop,
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('image rules', () {
    test('an empty or oversized image is refused without uploading', () async {
      final useCase = getIt<UpdateProfileAvatarUseCase>();

      final empty = await useCase(bytes: Uint8List(0));
      expect(
        ((empty as Error<ProfileEntity>).error as ProfileFailure).type,
        ProfileFailureType.invalidImage,
      );

      final huge = await useCase(
        bytes: Uint8List(UpdateProfileAvatarUseCase.maxBytes + 1),
      );
      expect(
        ((huge as Error<ProfileEntity>).error as ProfileFailure).type,
        ProfileFailureType.imageTooLarge,
      );

      expect(profile.savedAvatars, isEmpty);
    });

    test('a normal image is uploaded', () async {
      final result = await getIt<UpdateProfileAvatarUseCase>()(bytes: tinyPng);
      expect(result is Ok<ProfileEntity>, isTrue);
      expect(profile.savedAvatars, [tinyPng]);
    });
  });

  group('Change image on the Profile screen', () {
    Future<void> openProfile(WidgetTester tester) async {
      await tester.pumpWidget(const App());
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_profile')));
      await tester.pumpAndSettle();
    }

    Future<void> openDialog(WidgetTester tester) async {
      await openProfile(tester);
      await tester.ensureVisible(find.text('Change image'));
      await tester.tap(find.text('Change image'));
      await tester.pumpAndSettle();
      expect(find.byType(ChangeImageDialog), findsOneWidget);
    }

    Future<void> chooseGallery(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('pick_gallery')));
      await tester.pumpAndSettle();
    }

    /// The image inside the card's avatar, if there is one.
    ImageProvider? cardImage(WidgetTester tester) {
      final images = find.descendant(
        of: find.byType(ProfileCard),
        matching: find.byType(Image),
      );
      if (images.evaluate().isEmpty) return null;
      return tester.widget<Image>(images).image;
    }

    testWidgets('opens a dialog with Camera, Gallery, Cancel and Save', (tester) async {
      await openDialog(tester);

      expect(find.text('Change image'), findsNWidgets(2)); // row + dialog title
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('cannot be dismissed by tapping outside or by the back button', (tester) async {
      await openDialog(tester);

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(ChangeImageDialog), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ChangeImageDialog), findsOneWidget);
    });

    testWidgets('Cancel closes it without uploading', (tester) async {
      await openDialog(tester);
      await chooseGallery(tester);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(ChangeImageDialog), findsNothing);
      expect(profile.savedAvatars, isEmpty);
      expect(cardImage(tester), isNull);
    });

    testWidgets('Save does nothing until an image has been chosen', (tester) async {
      await openDialog(tester);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(ChangeImageDialog), findsOneWidget);
      expect(profile.savedAvatars, isEmpty);
    });

    testWidgets('gallery, then crop, then Save updates the avatar at once', (tester) async {
      await openDialog(tester);

      await chooseGallery(tester);
      expect(camera.requested, [ImageSource.gallery]);
      expect(crop.calls, 1);

      // The preview now shows the cropped image.
      final preview = tester.widget<Image>(find.descendant(
        of: find.byKey(const Key('image_preview')),
        matching: find.byType(Image),
      ),);
      expect(preview.image, isA<MemoryImage>());

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(ChangeImageDialog), findsNothing);
      expect(profile.savedAvatars, [tinyPng]);
      // The profile card shows the new image straight away.
      expect(cardImage(tester), isA<MemoryImage>());
    });

    testWidgets('the camera option uses the camera', (tester) async {
      await openDialog(tester);

      await tester.tap(find.byKey(const Key('pick_camera')));
      await tester.pumpAndSettle();

      expect(camera.requested, [ImageSource.camera]);
      expect(crop.calls, 1);
    });

    testWidgets('a refused camera permission explains it and saves nothing', (tester) async {
      camera.error = const CameraPermissionException();
      await openDialog(tester);

      await tester.tap(find.byKey(const Key('pick_camera')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Camera access is needed'), findsOneWidget);
      expect(crop.calls, 0);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(profile.savedAvatars, isEmpty);
      expect(find.byType(ChangeImageDialog), findsOneWidget);
    });

    testWidgets('backing out of the picker or the crop changes nothing', (tester) async {
      await openDialog(tester);

      camera.result = null; // closed the gallery
      await chooseGallery(tester);
      expect(crop.calls, 0);

      camera.result = XFile.fromData(tinyPng, name: 'photo.jpg');
      crop.result = null; // cancelled the crop
      await chooseGallery(tester);
      expect(crop.calls, 1);

      expect(find.textContaining('Could not'), findsNothing);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(profile.savedAvatars, isEmpty);
    });

    testWidgets('shows a spinner while saving and blocks Cancel', (tester) async {
      final gate = Completer<void>();
      profile.avatarGate = gate.future;
      await openDialog(tester);
      await chooseGallery(tester);

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(ChangeImageDialog),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'), warnIfMissed: false);
      await tester.pump();
      expect(find.byType(ChangeImageDialog), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ChangeImageDialog), findsNothing);
      expect(cardImage(tester), isA<MemoryImage>());
    });

    testWidgets('a failed upload shows the error, keeps the dialog, and can be retried', (tester) async {
      profile.avatarFailure = const Result.error(
        ProfileFailure(ProfileFailureType.network),
      );
      await openDialog(tester);
      await chooseGallery(tester);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(ChangeImageDialog), findsOneWidget);
      expect(
        find.text('No internet connection. Please check it and try again.'),
        findsOneWidget,
      );
      expect(cardImage(tester), isNull);

      profile.avatarFailure = null;
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(ChangeImageDialog), findsNothing);
      expect(cardImage(tester), isA<MemoryImage>());
    });

    testWidgets('a saved image is loaded when the profile opens', (tester) async {
      profile.avatarUrl = 'https://example.com/avatar.jpg';
      await openProfile(tester);

      expect(cardImage(tester), isA<NetworkImage>());
    });
  });
}
