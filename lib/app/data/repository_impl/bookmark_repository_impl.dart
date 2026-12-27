import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/bookmark/bookmark_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/bookmark_entity.dart';
import 'package:inkleaf/app/domain/repository/bookmark_repository.dart';

class BookmarkRepositoryImpl implements BookmarkRepository {
  final BookmarkRemoteDataSource _dataSource;

  BookmarkRepositoryImpl(this._dataSource);

  @override
  Future<Result<List<BookmarkEntity>>> getBookmarks(String bookId) {
    return _run(() => _dataSource.getBookmarks(bookId));
  }

  @override
  Future<Result<BookmarkEntity>> addBookmark({
    required String bookId,
    required int page,
    String? label,
  }) {
    return _run(
      () => _dataSource.addBookmark(bookId: bookId, page: page, label: label),
    );
  }

  @override
  Future<Result<void>> removeBookmark(String id) {
    return _run(() => _dataSource.removeBookmark(id));
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
