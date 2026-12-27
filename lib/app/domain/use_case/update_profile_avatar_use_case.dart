import 'dart:typed_data';

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/profile_failure.dart';
import 'package:inkleaf/app/domain/entities/profile_entity.dart';
import 'package:inkleaf/app/domain/repository/profile_repository.dart';

/// Saves the user's profile image after checking it is something we can store.
class UpdateProfileAvatarUseCase {
  final ProfileRepository _repository;

  const UpdateProfileAvatarUseCase(this._repository);

  /// The storage bucket accepts files up to 2 MB.
  static const int maxBytes = 2 * 1024 * 1024;

  Future<Result<ProfileEntity>> call({required Uint8List bytes}) async {
    if (bytes.isEmpty) {
      return const Result.error(
          ProfileFailure(ProfileFailureType.invalidImage),);
    }
    if (bytes.length > maxBytes) {
      return const Result.error(
          ProfileFailure(ProfileFailureType.imageTooLarge),);
    }
    return _repository.updateAvatar(bytes: bytes);
  }
}
