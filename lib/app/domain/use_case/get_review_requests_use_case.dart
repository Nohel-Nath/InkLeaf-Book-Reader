import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/review_request_entity.dart';
import 'package:inkleaf/app/domain/repository/review_repository.dart';

/// The sharing requests waiting for the admin, oldest first.
class GetReviewRequestsUseCase {
  final ReviewRepository _repository;

  const GetReviewRequestsUseCase(this._repository);

  Future<Result<List<ReviewRequestEntity>>> call() {
    return _repository.getPendingRequests();
  }
}
