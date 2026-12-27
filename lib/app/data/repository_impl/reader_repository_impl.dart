import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/reader/reader_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/reader_book.dart';
import 'package:inkleaf/app/domain/repository/reader_repository.dart';

class ReaderRepositoryImpl implements ReaderRepository {
  final ReaderRemoteDataSource _dataSource;

  ReaderRepositoryImpl(this._dataSource);

  @override
  Future<Result<ReaderBook>> getReadableBook(String id) async {
    try {
      return Result.ok(await _dataSource.getReadableBook(id));
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}