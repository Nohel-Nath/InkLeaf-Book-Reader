import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/domain/repository/user_settings_repository.dart';

class SetReadingModeUseCase {
  final UserSettingsRepository _repository;

  const SetReadingModeUseCase(this._repository);

  Future<Result<void>> call({required ReadingMode mode}) {
    return _repository.setReadingMode(mode);
  }
}
