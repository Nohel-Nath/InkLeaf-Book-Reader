import 'dart:typed_data';

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/profile/profile_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/profile_entity.dart';
import 'package:inkleaf/app/domain/repository/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource _dataSource;

  ProfileRepositoryImpl(this._dataSource);

  @override
  Future<Result<ProfileEntity>> getProfile() => _run(_dataSource.getProfile);

  @override
  Future<Result<ProfileEntity>> updateName({required String name}) {
    return _run(() => _dataSource.updateName(name: name));
  }

  @override
  Future<Result<ProfileEntity>> updateAvatar({required Uint8List bytes}) {
    return _run(() => _dataSource.updateAvatar(bytes: bytes));
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
