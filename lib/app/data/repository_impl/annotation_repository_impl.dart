import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/annotation/annotation_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/repository/annotation_repository.dart';

class AnnotationRepositoryImpl implements AnnotationRepository {
  final AnnotationRemoteDataSource _dataSource;

  AnnotationRepositoryImpl(this._dataSource);

  @override
  Future<Result<List<AnnotationEntity>>> getAnnotations(String bookId) {
    return _run(() => _dataSource.getAnnotations(bookId));
  }

  @override
  Future<Result<AnnotationEntity>> addAnnotation({
    required String bookId,
    required AnnotationEntity annotation,
  }) {
    return _run(
          () => _dataSource.addAnnotation(bookId: bookId, annotation: annotation),
    );
  }

  @override
  Future<Result<void>> removeAnnotation(String id) {
    return _run(() => _dataSource.removeAnnotation(id));
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}