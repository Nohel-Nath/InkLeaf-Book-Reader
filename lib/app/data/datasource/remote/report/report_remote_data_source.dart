import 'package:inkleaf/app/domain/entities/reported_item_entity.dart';

abstract class ReportRemoteDataSource {
  Future<void> submit({
    required String bookId,
    required String reason,
    required String? details,
  });

  Future<List<ReportedItemEntity>> getOpenReports();

  Future<void> dismiss(String bookId);

  Future<void> remove(String bookId, {required String reason});
}
