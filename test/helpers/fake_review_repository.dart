import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/review_request_entity.dart';
import 'package:inkleaf/app/domain/repository/review_repository.dart';

/// An in-memory [ReviewRepository] so tests never touch Supabase.
class FakeReviewRepository implements ReviewRepository {
  /// The requests "waiting".
  final List<ReviewRequestEntity> pending = [];

  /// When set, every call fails with this.
  Exception? failure;

  /// The ids approved, and the (id, reason) pairs rejected, in order.
  final List<String> approved = [];
  final List<(String, String)> rejected = [];

  @override
  Future<Result<List<ReviewRequestEntity>>> getPendingRequests() async {
    final error = failure;
    if (error != null) return Result.error(error);
    return Result.ok(List.of(pending));
  }

  /// What the live notes count reports.
  int liveNotes = 0;

  @override
  Future<Result<int>> getLiveNotesCount() async {
    final error = failure;
    if (error != null) return Result.error(error);
    return Result.ok(liveNotes);
  }

  @override
  Future<Result<void>> approve(String bookId) async {
    final error = failure;
    if (error != null) return Result.error(error);
    approved.add(bookId);
    pending.removeWhere((r) => r.bookId == bookId);
    return const Result.ok(null);
  }

  /// The (request id, classic id) pairs closed as classics, in order.
  final List<(String, String)> closedAsClassic = [];

  @override
  Future<Result<void>> closeAsClassic(
    String bookId, {
    required String classicBookId,
  }) async {
    final error = failure;
    if (error != null) return Result.error(error);
    closedAsClassic.add((bookId, classicBookId));
    pending.removeWhere((r) => r.bookId == bookId);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> reject(String bookId, {required String reason}) async {
    final error = failure;
    if (error != null) return Result.error(error);
    rejected.add((bookId, reason));
    pending.removeWhere((r) => r.bookId == bookId);
    return const Result.ok(null);
  }
}
