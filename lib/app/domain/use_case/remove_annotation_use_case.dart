import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/annotation_repository.dart';

class RemoveAnnotationUseCase {
  final AnnotationRepository _repository;

  const RemoveAnnotationUseCase(this._repository);

  Future<Result<void>> call(String id) => _repository.removeAnnotation(id);
}