import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reported_item_entity.dart';
import 'package:inkleaf/app/domain/repository/report_repository.dart';

/// The items readers reported that the admin has not decided yet.
class GetOpenReportsUseCase {
  final ReportRepository _repository;

  const GetOpenReportsUseCase(this._repository);

  Future<Result<List<ReportedItemEntity>>> call() {
    return _repository.getOpenReports();
  }
}
