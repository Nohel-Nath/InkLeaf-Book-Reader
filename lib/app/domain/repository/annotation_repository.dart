import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';

abstract class AnnotationRepository {
  /// All of the signed-in reader's marks in [bookId], in one request.
  Future<Result<List<AnnotationEntity>>> getAnnotations(String bookId);

  /// Saves [annotation] and returns it with its database id.
  Future<Result<AnnotationEntity>> addAnnotation({
    required String bookId,
    required AnnotationEntity annotation,
  });

  /// Removes the mark [id]. Removing one that is already gone succeeds.
  Future<Result<void>> removeAnnotation(String id);
}