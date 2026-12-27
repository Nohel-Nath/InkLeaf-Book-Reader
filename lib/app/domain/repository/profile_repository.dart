import 'dart:typed_data';

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/profile_entity.dart';

abstract class ProfileRepository {
  /// The signed-in user's profile.
  Future<Result<ProfileEntity>> getProfile();

  /// Saves [name] as the signed-in user's name and returns the saved profile.
  Future<Result<ProfileEntity>> updateName({required String name});

  /// Uploads [bytes] (a JPEG) as the signed-in user's profile image, replaces
  /// the previous one, and returns the saved profile.
  Future<Result<ProfileEntity>> updateAvatar({required Uint8List bytes});
}
