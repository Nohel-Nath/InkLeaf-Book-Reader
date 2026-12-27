import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/review/review_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/review_request_entity.dart';
import 'package:inkleaf/app/domain/repository/review_repository.dart';

class ReviewRepositoryImpl implements ReviewRepository {
  final ReviewRemoteDataSource _dataSource;

  ReviewRepositoryImpl(this._dataSource);

  @override
  Future<Result<List<ReviewRequestEntity>>> getPendingRequests() {
    return _run(_dataSource.getPendingRequests);
  }

  @override
  Future<Result<int>> getLiveNotesCount() => _run(_dataSource.getLiveNotesCount);

  @override
  Future<Result<void>> approve(String bookId) {
    return _run(() => _dataSource.approve(bookId));
  }

  @override
  Future<Result<void>> closeAsClassic(
    String bookId, {
    required String classicBookId,
  }) {
    return _run(
      () => _dataSource.closeAsClassic(bookId, classicBookId: classicBookId),
    );
  }

  @override
  Future<Result<void>> reject(String bookId, {required String reason}) {
    return _run(() => _dataSource.reject(bookId, reason: reason));
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
