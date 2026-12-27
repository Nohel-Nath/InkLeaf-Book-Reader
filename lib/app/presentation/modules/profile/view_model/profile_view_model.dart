import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/camera_service.dart';
import 'package:inkleaf/app/core/services/crop_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/core/exceptions/auth_failure.dart';
import 'package:inkleaf/app/domain/use_case/delete_account_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_current_user_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_profile_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_reading_mode_use_case.dart';
import 'package:inkleaf/app/domain/use_case/log_out_use_case.dart';
import 'package:inkleaf/app/domain/use_case/set_reading_mode_use_case.dart';
import 'package:inkleaf/app/domain/use_case/update_profile_avatar_use_case.dart';
import 'package:inkleaf/app/domain/use_case/update_profile_name_use_case.dart';
import 'package:inkleaf/app/domain/use_case/verify_password_use_case.dart';
import 'package:inkleaf/app/utils/auth_failure_message.dart';
import 'package:inkleaf/app/utils/log.dart';
import 'package:inkleaf/app/utils/profile_failure_message.dart';

/// Where a new profile image comes from.
enum AvatarSource { camera, gallery }

/// The outcome of choosing a profile image: the cropped image, nothing (the
/// user backed out), or a message explaining what went wrong.
class AvatarPick {
  final Uint8List? bytes;
  final String? errorMessage;

  const AvatarPick.picked(Uint8List this.bytes) : errorMessage = null;

  const AvatarPick.cancelled()
      : bytes = null,
        errorMessage = null;

  const AvatarPick.failed(String this.errorMessage) : bytes = null;
}

class ProfileViewModel extends ViewModel {
  final GetCurrentUserUseCase _getCurrentUser = getIt<GetCurrentUserUseCase>();
  final GetProfileUseCase _getProfile = getIt<GetProfileUseCase>();
  final UpdateProfileNameUseCase _updateName =
      getIt<UpdateProfileNameUseCase>();
  final UpdateProfileAvatarUseCase _updateAvatar =
      getIt<UpdateProfileAvatarUseCase>();
  final LogOutUseCase _logOut = getIt<LogOutUseCase>();
  final VerifyPasswordUseCase _verifyPassword = getIt<VerifyPasswordUseCase>();
  final DeleteAccountUseCase _deleteAccount = getIt<DeleteAccountUseCase>();
  final GetReadingModeUseCase _getReadingMode = getIt<GetReadingModeUseCase>();
  final SetReadingModeUseCase _setReadingMode = getIt<SetReadingModeUseCase>();
  final CameraService _camera = getIt<CameraService>();
  final CropService _crop = getIt<CropService>();

  String get email => _getCurrentUser()?.email ?? '';

  /// The user's chosen name, or null until they set one. Changing it updates
  /// the profile card straight away.
  late final MutableState<String?> name =
      createMutableState<String?>(initialValue: null);

  /// The user's profile image, or null to show their initials. After a save
  /// this holds the image just chosen, so it appears without waiting for a
  /// download.
  late final MutableState<ImageProvider?> avatar =
      createMutableState<ImageProvider?>(initialValue: null);

  /// What the card shows on its first line: the name once there is one,
  /// otherwise the email.
  String get title => name.value ?? email;

  /// The email goes underneath only when the first line is a name.
  String? get subtitle => name.value == null ? null : email;

  /// One or two capital letters for the avatar.
  String get initials {
    final source = (name.value ?? email).trim();
    if (source.isEmpty) return '?';
    if (name.value == null) return source.substring(0, 1).toUpperCase();
    final parts = source.split(RegExp(r'\s+'));
    final letters = parts.take(2).map((p) => p.substring(0, 1)).join();
    return letters.toUpperCase();
  }

  /// Loads the saved name and image. If they cannot be loaded the card simply
  /// keeps showing the email and initials, so nothing is shown to the user.
  Future<void> loadProfile() async {
    final result = await _getProfile();
    switch (result) {
      case Ok(:final value):
        name.value = value.name;
        final url = value.avatarUrl;
        avatar.value = url == null ? null : NetworkImage(url);
      case Error():
        break;
    }
  }

  /// Saves [input] as the user's name. Returns null on success, or a message
  /// to show to the user when it could not be saved.
  Future<String?> saveName(String input) async {
    final result = await _updateName(name: input);
    switch (result) {
      case Ok(:final value):
        name.value = value.name;
        return null;
      case Error(:final error):
        return profileErrorMessage(error);
    }
  }

  /// Asks for the camera permission if needed, lets the user pick a photo,
  /// then lets them crop it to a square.
  Future<AvatarPick> pickAvatar(AvatarSource source) async {
    try {
      final picked = await _camera.pickImage(
        source == AvatarSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
      );
      if (picked == null) return const AvatarPick.cancelled();

      final cropped = await _crop.cropAvatar(picked);
      if (cropped == null) return const AvatarPick.cancelled();

      return AvatarPick.picked(await cropped.readAsBytes());
    } on CameraPermissionException {
      return const AvatarPick.failed(
        'Camera access is needed to take a photo. '
        'You can allow it in your phone settings.',
      );
    } catch (e) {
      Log.error('Picking a profile image failed: $e');
      return const AvatarPick.failed(
        'Could not load that image. Please try another one.',
      );
    }
  }

  /// Uploads [bytes] as the profile image. Returns null on success, or a
  /// message to show to the user when it could not be saved.
  Future<String?> saveAvatar(Uint8List bytes) async {
    final result = await _updateAvatar(bytes: bytes);
    switch (result) {
      case Ok():
        avatar.value = MemoryImage(bytes);
        return null;
      case Error(:final error):
        return profileErrorMessage(error);
    }
  }

  /// True while logging out, so the row shows a spinner and ignores taps.
  late final MutableState<bool> isLoggingOut =
      createMutableState<bool>(initialValue: false);

  /// Logs the user out of this device. Returns null on success, or a message
  /// to show to the user when they are still logged in.
  Future<String?> logOut() async {
    isLoggingOut.value = true;
    try {
      final result = await _logOut();
      switch (result) {
        case Ok():
          return null;
        case Error(:final error):
          return authErrorMessage(error);
      }
    } finally {
      isLoggingOut.value = false;
    }
  }

  /// Checks the password typed in the Delete account dialog. Returns null when
  /// it is right, or the message to show under the field.
  Future<String?> checkPassword(String password) async {
    final result = await _verifyPassword(password);
    switch (result) {
      case Ok():
        return null;
      case Error(:final error):
        if (error is AuthFailure &&
            error.type == AuthFailureType.invalidCredentials) {
          return 'Wrong password. Try again.';
        }
        return authErrorMessage(error);
    }
  }

  /// True while the account is being deleted, so the row shows a spinner.
  late final MutableState<bool> isDeleting =
      createMutableState<bool>(initialValue: false);

  /// Deletes the account and everything in it. Returns null on success, or a
  /// message to show when it could not be deleted.
  Future<String?> deleteAccount() async {
    isDeleting.value = true;
    try {
      final result = await _deleteAccount();
      switch (result) {
        case Ok():
          return null;
        case Error(:final error):
          return authErrorMessage(error);
      }
    } finally {
      isDeleting.value = false;
    }
  }

  late final MutableState<ReadingMode> readingMode =
      createMutableState<ReadingMode>(initialValue: ReadingMode.swipe);

  /// Loads the saved page-turning mode. If it cannot be loaded the switch
  /// simply keeps showing the default (Swipe).
  Future<void> loadReadingMode() async {
    final result = await _getReadingMode();
    if (result case Ok(:final value)) readingMode.value = value;
  }

  /// Saves the page-turning mode. The switch changes at once; if saving
  /// fails it goes back. Returns null on success, or a message to show.
  Future<String?> selectReadingMode(ReadingMode mode) async {
    final previous = readingMode.value;
    if (mode == previous) return null;
    readingMode.value = mode;

    final result = await _setReadingMode(mode: mode);
    switch (result) {
      case Ok():
        return null;
      case Error(:final error):
        readingMode.value = previous;
        return profileErrorMessage(error);
    }
  }
}
