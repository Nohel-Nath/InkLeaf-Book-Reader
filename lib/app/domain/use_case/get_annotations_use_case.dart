import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/repository/annotation_repository.dart';

class GetAnnotationsUseCase {
  final AnnotationRepository _repository;

  const GetAnnotationsUseCase(this._repository);

  Future<Result<List<AnnotationEntity>>> call(String bookId) {
    return _repository.getAnnotations(bookId);
  }
}