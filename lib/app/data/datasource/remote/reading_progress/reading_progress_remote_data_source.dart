import 'package:inkleaf/app/domain/entities/reading_progress_entity.dart';

abstract class ReadingProgressRemoteDataSource {
  Future<ReadingProgressEntity?> getProgress(String bookId);

  Future<void> saveProgress(String bookId, ReadingProgressEntity progress);
}