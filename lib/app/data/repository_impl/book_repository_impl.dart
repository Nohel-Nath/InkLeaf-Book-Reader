import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/book/book_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/entities/published_book_details.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';

class BookRepositoryImpl implements BookRepository {
  final BookRemoteDataSource _dataSource;

  BookRepositoryImpl(this._dataSource);

  @override
  Future<Result<void>> renameBook({required String id, required String title}) {
    return _run(() => _dataSource.renameBook(id: id, title: title));
  }

  @override
  Future<Result<void>> setProtected({
    required String id,
    required bool isProtected,
  }) {
    return _run(
      () => _dataSource.setProtected(id: id, isProtected: isProtected),
    );
  }

  @override
  Future<Result<void>> submitForReview({
    required String id,
    required String kind,
    required String? description,
    PublishedBookDetails? details,
  }) {
    return _run(
      () => _dataSource.submitForReview(
        id: id,
        kind: kind,
        description: description,
        details: details,
      ),
    );
  }

  @override
  Future<Result<void>> stopSharing(String id) {
    return _run(() => _dataSource.stopSharing(id));
  }

  @override
  Future<Result<void>> deleteBook(String id) {
    return _run(() => _dataSource.deleteBook(id));
  }

  @override
  Future<Result<List<BookEntity>>> getMyBooks() {
    return _run(_dataSource.getMyBooks);
  }

  @override
  Future<Result<List<BookEntity>>> getMyRecentBooks({required int limit}) {
    return _run(() => _dataSource.getMyRecentBooks(limit: limit));
  }

  @override
  Future<Result<List<BookEntity>>> getRecentClassicBooks({
    required int limit,
  }) {
    return _run(() => _dataSource.getRecentClassicBooks(limit: limit));
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
