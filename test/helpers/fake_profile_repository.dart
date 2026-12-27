import 'dart:typed_data';

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/profile_entity.dart';
import 'package:inkleaf/app/domain/repository/profile_repository.dart';

/// An in-memory [ProfileRepository] so tests never touch Supabase.
class FakeProfileRepository implements ProfileRepository {
  /// The name currently "stored". Null until one is saved.
  String? name;

  /// The link to the stored profile image, if any.
  String? avatarUrl;

  /// When set, saving a name fails with this instead of succeeding.
  Result<ProfileEntity>? updateFailure;

  /// When set, saving an image fails with this instead of succeeding.
  Result<ProfileEntity>? avatarFailure;

  /// When set, saving an image waits for it first.
  Future<void>? avatarGate;

  /// Every image that actually reached the repository, in order.
  final List<Uint8List> savedAvatars = [];

  /// When set, saving waits for it first, to test the loading state.
  Future<void>? updateGate;

  /// Every name that actually reached the repository, in order.
  final List<String> savedNames = [];

  @override
  Future<Result<ProfileEntity>> getProfile() async {
    return Result.ok(
      ProfileEntity(id: 'user-1', name: name, avatarUrl: avatarUrl),
    );
  }

  @override
  Future<Result<ProfileEntity>> updateName({required String name}) async {
    savedNames.add(name);
    final gate = updateGate;
    if (gate != null) await gate;
    final failure = updateFailure;
    if (failure != null) return failure;
    this.name = name;
    return Result.ok(ProfileEntity(id: 'user-1', name: name));
  }

  @override
  Future<Result<ProfileEntity>> updateAvatar({required Uint8List bytes}) async {
    savedAvatars.add(bytes);
    final gate = avatarGate;
    if (gate != null) await gate;
    final failure = avatarFailure;
    if (failure != null) return failure;
    avatarUrl = 'https://example.com/avatar.jpg';
    return Result.ok(
      ProfileEntity(id: 'user-1', name: name, avatarUrl: avatarUrl),
    );
  }
}
