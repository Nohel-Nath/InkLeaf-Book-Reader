import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/reading_progress/reading_progress_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/reading_progress_entity.dart';
import 'package:inkleaf/app/domain/repository/reading_progress_repository.dart';

class ReadingProgressRepositoryImpl implements ReadingProgressRepository {
  final ReadingProgressRemoteDataSource _dataSource;

  ReadingProgressRepositoryImpl(this._dataSource);

  @override
  Future<Result<ReadingProgressEntity?>> getProgress(String bookId) async {
    try {
      return Result.ok(await _dataSource.getProgress(bookId));
    } on Exception catch (e, st) {
      return Result.error(e, st);
    } catch (e, st) {
      // A row in an unexpected shape throws an Error, not an Exception.
      return Result.error(Exception('$e'), st);
    }
  }

  @override
  Future<Result<void>> saveProgress(
      String bookId,
      ReadingProgressEntity progress,
      ) async {
    try {
      await _dataSource.saveProgress(bookId, progress);
      return const Result.ok(null);
    } on Exception catch (e, st) {
      return Result.error(e, st);
    } catch (e, st) {
      return Result.error(Exception('$e'), st);
    }
  }
}