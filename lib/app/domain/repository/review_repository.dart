import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/review_request_entity.dart';

/// The admin's side of sharing: the requests waiting and the decisions.
abstract class ReviewRepository {
  /// Requests waiting for a decision, oldest first.
  Future<Result<List<ReviewRequestEntity>>> getPendingRequests();

  /// How many readers' notes and writing are live in Explore.
  Future<Result<int>> getLiveNotesCount();

  /// Makes the book public.
  Future<Result<void>> approve(String bookId);

  /// Closes a request for a published book that the admin added as the
  /// classic [classicBookId]. The reader's own book is not published: it goes
  /// back to private, unchanged, and remembers which classic was made.
  Future<Result<void>> closeAsClassic(
    String bookId, {
    required String classicBookId,
  });

  /// Sends the book back to private with [reason] for its owner to read.
  Future<Result<void>> reject(String bookId, {required String reason});
}
