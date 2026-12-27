import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reading_progress_entity.dart';
import 'package:inkleaf/app/domain/repository/reading_progress_repository.dart';

class SaveReadingProgressUseCase {
  final ReadingProgressRepository _repository;

  const SaveReadingProgressUseCase(this._repository);

  Future<Result<void>> call(String bookId, ReadingProgressEntity progress) {
    return _repository.saveProgress(bookId, progress);
  }
}