import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/classic_book/classic_book_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/classic_book_draft.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/classic_book_update.dart';
import 'package:inkleaf/app/domain/repository/classic_book_repository.dart';

class ClassicBookRepositoryImpl implements ClassicBookRepository {
  final ClassicBookRemoteDataSource _dataSource;

  ClassicBookRepositoryImpl(this._dataSource);

  @override
  Future<Result<ClassicBookEntity>> addClassicBook(
    ClassicBookDraft draft,
  ) async {
    try {
      return Result.ok(await _dataSource.addClassicBook(draft));
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }

  @override
  Future<Result<int>> getLiveClassicCount() async {
    try {
      return Result.ok(await _dataSource.getLiveClassicCount());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }

  @override
  Future<Result<List<ClassicBookEntity>>> getClassicBooks() async {
    try {
      return Result.ok(await _dataSource.getClassicBooks());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }

  @override
  Future<Result<ClassicBookEntity>> updateClassicBook(
    ClassicBookUpdate update,
  ) async {
    try {
      return Result.ok(await _dataSource.updateClassicBook(update));
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }

  @override
  Future<Result<void>> deleteClassicBook(String id) async {
    try {
      await _dataSource.deleteClassicBook(id);
      return const Result.ok(null);
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
