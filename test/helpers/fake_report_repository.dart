import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reported_item_entity.dart';
import 'package:inkleaf/app/domain/repository/report_repository.dart';

/// An in-memory [ReportRepository] so tests never touch Supabase.
class FakeReportRepository implements ReportRepository {
  /// The reported items "waiting".
  final List<ReportedItemEntity> open = [];

  /// When set, every call fails with this.
  Exception? failure;

  /// The ids dismissed, and the (id, reason) pairs removed, in order.
  final List<String> dismissed = [];
  final List<(String, String)> removed = [];

  /// Every report a reader sent, as (id, reason, details).
  final List<(String, String, String?)> submitted = [];

  @override
  Future<Result<void>> submit({
    required String bookId,
    required String reason,
    required String? details,
  }) async {
    final error = failure;
    if (error != null) return Result.error(error);
    submitted.add((bookId, reason, details));
    return const Result.ok(null);
  }

  @override
  Future<Result<List<ReportedItemEntity>>> getOpenReports() async {
    final error = failure;
    if (error != null) return Result.error(error);
    return Result.ok(List.of(open));
  }

  @override
  Future<Result<void>> dismiss(String bookId) async {
    final error = failure;
    if (error != null) return Result.error(error);
    dismissed.add(bookId);
    open.removeWhere((r) => r.bookId == bookId);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> remove(String bookId, {required String reason}) async {
    final error = failure;
    if (error != null) return Result.error(error);
    removed.add((bookId, reason));
    open.removeWhere((r) => r.bookId == bookId);
    return const Result.ok(null);
  }
}
