import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/user_settings/user_settings_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/domain/repository/user_settings_repository.dart';

class UserSettingsRepositoryImpl implements UserSettingsRepository {
  final UserSettingsRemoteDataSource _dataSource;

  UserSettingsRepositoryImpl(this._dataSource);

  @override
  Future<Result<ReadingMode>> getReadingMode() => _run(_dataSource.getReadingMode);

  @override
  Future<Result<void>> setReadingMode(ReadingMode mode) {
    return _run(() => _dataSource.setReadingMode(mode));
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}