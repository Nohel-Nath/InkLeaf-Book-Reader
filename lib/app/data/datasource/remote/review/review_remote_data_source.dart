import 'package:inkleaf/app/domain/entities/review_request_entity.dart';

abstract class ReviewRemoteDataSource {
  Future<List<ReviewRequestEntity>> getPendingRequests();

  Future<int> getLiveNotesCount();

  Future<void> approve(String bookId);

  Future<void> closeAsClassic(String bookId, {required String classicBookId});

  Future<void> reject(String bookId, {required String reason});
}
