import 'package:inkleaf/app/domain/entities/annotation_entity.dart';

abstract class AnnotationRemoteDataSource {
  Future<List<AnnotationEntity>> getAnnotations(String bookId);

  Future<AnnotationEntity> addAnnotation({
    required String bookId,
    required AnnotationEntity annotation,
  });

  Future<void> removeAnnotation(String id);
}