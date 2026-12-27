import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/domain/repository/user_settings_repository.dart';

class GetReadingModeUseCase extends NoParamUseCase<ReadingMode> {
  final UserSettingsRepository _repository;

  const GetReadingModeUseCase(this._repository);

  @override
  Future<Result<ReadingMode>> call() => _repository.getReadingMode();
}