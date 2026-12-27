import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';

abstract class UserSettingsRepository {
  /// The signed-in reader's page-turning mode ([ReadingMode.swipe] if they
  /// have never chosen one).
  Future<Result<ReadingMode>> getReadingMode();

  /// Saves the reader's page-turning mode.
  Future<Result<void>> setReadingMode(ReadingMode mode);
}