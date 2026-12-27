import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/report_repository.dart';

/// Reports an item in Explore to the admin. The uploader never sees who
/// reported it. The details are trimmed and left out when empty.
class SubmitReportUseCase {
  final ReportRepository _repository;

  const SubmitReportUseCase(this._repository);

  Future<Result<void>> call({
    required String bookId,
    required String reason,
    String? details,
  }) {
    final text = details?.trim();
    return _repository.submit(
      bookId: bookId,
      reason: reason,
      details: text == null || text.isEmpty ? null : text,
    );
  }
}
