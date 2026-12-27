import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reported_item_entity.dart';

/// The admin's side of reports: what readers flagged and the decisions.
abstract class ReportRepository {
  /// A reader's report on an item in Explore.
  Future<Result<void>> submit({
    required String bookId,
    required String reason,
    required String? details,
  });

  /// Items with open reports, the most recently reported first.
  Future<Result<List<ReportedItemEntity>>> getOpenReports();

  /// Closes every open report on the book; the item stays in Explore.
  Future<Result<void>> dismiss(String bookId);

  /// Takes the item out of Explore (private again, with [reason] for its
  /// owner) and closes every open report on it.
  Future<Result<void>> remove(String bookId, {required String reason});
}
