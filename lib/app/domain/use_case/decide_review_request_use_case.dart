import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/review_repository.dart';

/// The admin's decision on a sharing request: approve it (the book becomes
/// public) or reject it (the book goes back to private with a reason).
class DecideReviewRequestUseCase {
  final ReviewRepository _repository;

  const DecideReviewRequestUseCase(this._repository);

  Future<Result<void>> approve(String bookId) => _repository.approve(bookId);

  /// The request was for a published book and the admin added it as a
  /// classic: close the request and leave the reader's book private.
  Future<Result<void>> closeAsClassic(
    String bookId, {
    required String classicBookId,
  }) {
    return _repository.closeAsClassic(bookId, classicBookId: classicBookId);
  }

  Future<Result<void>> reject(String bookId, {required String reason}) {
    return _repository.reject(bookId, reason: reason);
  }
}
