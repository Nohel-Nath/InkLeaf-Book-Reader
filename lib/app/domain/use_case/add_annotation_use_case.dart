import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/repository/annotation_repository.dart';

class AddAnnotationUseCase {
  final AnnotationRepository _repository;

  const AddAnnotationUseCase(this._repository);

  Future<Result<AnnotationEntity>> call({
    required String bookId,
    required AnnotationEntity annotation,
  }) {
    return _repository.addAnnotation(bookId: bookId, annotation: annotation);
  }
}