import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reading_progress_entity.dart';

abstract class ReadingProgressRepository {
  /// The signed-in reader's progress in [bookId], or null if they have none.
  Future<Result<ReadingProgressEntity?>> getProgress(String bookId);

  /// Saves the reader's progress in [bookId], replacing the earlier one.
  Future<Result<void>> saveProgress(
      String bookId,
      ReadingProgressEntity progress,
      );
}