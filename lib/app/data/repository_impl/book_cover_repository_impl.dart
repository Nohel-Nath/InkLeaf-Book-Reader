import 'dart:typed_data';

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/book_cover/book_cover_remote_data_source.dart';
import 'package:inkleaf/app/domain/repository/book_cover_repository.dart';

class BookCoverRepositoryImpl implements BookCoverRepository {
  final BookCoverRemoteDataSource _dataSource;

  BookCoverRepositoryImpl(this._dataSource);

  @override
  Future<Result<void>> upload(String bookId, Uint8List png) {
    return _run(() => _dataSource.upload(bookId, png));
  }

  @override
  Future<Result<Uint8List?>> download(String bookId) {
    return _run(() => _dataSource.download(bookId));
  }

  @override
  Future<Result<bool>> hasCover(String bookId) {
    return _run(() => _dataSource.hasCover(bookId));
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
