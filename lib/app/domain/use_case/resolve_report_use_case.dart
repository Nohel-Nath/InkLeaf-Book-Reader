import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/report_repository.dart';

/// The admin's decision on a reported item: dismiss the reports (the item
/// stays in Explore) or remove the item (it becomes private, with a reason
/// its owner can read).
class ResolveReportUseCase {
  final ReportRepository _repository;

  const ResolveReportUseCase(this._repository);

  Future<Result<void>> dismiss(String bookId) => _repository.dismiss(bookId);

  Future<Result<void>> remove(String bookId, {required String reason}) {
    return _repository.remove(bookId, reason: reason);
  }
}
