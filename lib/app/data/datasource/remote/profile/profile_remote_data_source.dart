import 'dart:typed_data';

import 'package:inkleaf/app/domain/entities/profile_entity.dart';

abstract class ProfileRemoteDataSource {
  Future<ProfileEntity> getProfile();

  Future<ProfileEntity> updateName({required String name});

  Future<ProfileEntity> updateAvatar({required Uint8List bytes});
}
