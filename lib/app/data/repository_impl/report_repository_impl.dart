import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/report/report_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/reported_item_entity.dart';
import 'package:inkleaf/app/domain/repository/report_repository.dart';

class ReportRepositoryImpl implements ReportRepository {
  final ReportRemoteDataSource _dataSource;

  ReportRepositoryImpl(this._dataSource);

  @override
  Future<Result<void>> submit({
    required String bookId,
    required String reason,
    required String? details,
  }) {
    return _run(
      () => _dataSource.submit(
        bookId: bookId,
        reason: reason,
        details: details,
      ),
    );
  }

  @override
  Future<Result<List<ReportedItemEntity>>> getOpenReports() {
    return _run(_dataSource.getOpenReports);
  }

  @override
  Future<Result<void>> dismiss(String bookId) {
    return _run(() => _dataSource.dismiss(bookId));
  }

  @override
  Future<Result<void>> remove(String bookId, {required String reason}) {
    return _run(() => _dataSource.remove(bookId, reason: reason));
  }

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}
